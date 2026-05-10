//
//  CameraService.swift
//  和カメラ - AVFoundation を使った撮影サービス（v1.4: 写真専用）
//
//  - sessionQueue 上でセッション設定・撮影を行う
//  - VideoDataOutput が CIImage を MainActor の FramePublisher に流す
//  - PhotoOutput が high-quality な静止画を取得する
//

@preconcurrency import AVFoundation
import CoreImage
import UIKit

@MainActor
@Observable
final class CameraService: NSObject {

    enum FlashMode: String, CaseIterable, Identifiable {
        case auto, on, off
        var id: String { rawValue }
        var avMode: AVCaptureDevice.FlashMode {
            switch self {
            case .auto: return .auto
            case .on: return .on
            case .off: return .off
            }
        }
        var symbolName: String {
            switch self {
            case .auto: return "bolt.badge.a.fill"
            case .on: return "bolt.fill"
            case .off: return "bolt.slash.fill"
            }
        }
    }

    enum Position {
        case back, front
        var av: AVCaptureDevice.Position { self == .back ? .back : .front }
        mutating func toggle() { self = self == .back ? .front : .back }
    }

    // MARK: - Public observable state
    var isReady: Bool = false
    var flashMode: FlashMode = .auto
    var position: Position = .back
    var isCapturing: Bool = false
    var lastCapturedImage: UIImage?
    var isGridVisible: Bool = false

    /// プレビュー描画用 publisher。MetalCameraPreviewView がこれを購読する。
    let framePublisher = FramePublisher()

    // MARK: - AV pipeline (常に sessionQueue 上で操作する。UI スレッドからは触らない)
    @ObservationIgnored nonisolated(unsafe) let session = AVCaptureSession()
    @ObservationIgnored nonisolated private let sessionQueue = DispatchQueue(label: "wa.camera.session.queue")
    @ObservationIgnored nonisolated private let videoDataQueue = DispatchQueue(label: "wa.camera.video.queue")
    @ObservationIgnored nonisolated(unsafe) private let photoOutput = AVCapturePhotoOutput()
    @ObservationIgnored nonisolated(unsafe) private let videoOutput = AVCaptureVideoDataOutput()
    @ObservationIgnored nonisolated(unsafe) private var videoInput: AVCaptureDeviceInput?

    // 撮影完了コールバック（MainActor 上でのみ操作）
    private var captureContinuation: CheckedContinuation<UIImage, Error>?

    // MARK: - Lifecycle

    /// セッションを構築して開始する。カメラ権限が認可済みであることが前提。
    func configureAndStart() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            sessionQueue.async { [self] in
                configureSessionLocked()
                if !session.isRunning {
                    session.startRunning()
                }
                Task { @MainActor in
                    self.isReady = true
                }
                continuation.resume()
            }
        }
    }

    func startRunning() {
        sessionQueue.async { [self] in
            if !session.isRunning {
                session.startRunning()
            }
            Task { @MainActor in self.isReady = true }
        }
    }

    func stopRunning() {
        sessionQueue.async { [self] in
            if session.isRunning {
                session.stopRunning()
            }
        }
    }

    /// sessionQueue 上で同期的に呼ばれる前提のセッション設定処理。
    nonisolated private func configureSessionLocked() {
        session.beginConfiguration()
        session.sessionPreset = .photo

        for input in session.inputs { session.removeInput(input) }

        if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
           let input = try? AVCaptureDeviceInput(device: device),
           session.canAddInput(input) {
            session.addInput(input)
            videoInput = input
        }

        // 静止画出力
        if !session.outputs.contains(photoOutput), session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
            photoOutput.maxPhotoQualityPrioritization = .quality
        }

        // 動画フレーム出力（ライブプレビュー用）
        if !session.outputs.contains(videoOutput), session.canAddOutput(videoOutput) {
            videoOutput.alwaysDiscardsLateVideoFrames = true
            videoOutput.videoSettings = [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
            ]
            videoOutput.setSampleBufferDelegate(self, queue: videoDataQueue)
            session.addOutput(videoOutput)
        }
        // 接続の方向設定
        if let connection = videoOutput.connection(with: .video) {
            if connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
            connection.isVideoMirrored = false
        }

        session.commitConfiguration()
    }

    // MARK: - Toggle camera

    func switchCamera() {
        position.toggle()
        let target: AVCaptureDevice.Position = position.av
        sessionQueue.async { [self] in
            session.beginConfiguration()
            if let current = videoInput {
                session.removeInput(current)
            }
            if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: target),
               let input = try? AVCaptureDeviceInput(device: device),
               session.canAddInput(input) {
                session.addInput(input)
                videoInput = input
            }
            // 接続の方向を再設定
            if let connection = videoOutput.connection(with: .video) {
                if connection.isVideoRotationAngleSupported(90) {
                    connection.videoRotationAngle = 90
                }
                connection.isVideoMirrored = (target == .front)
            }
            session.commitConfiguration()
        }
    }

    // MARK: - Capture

    func capturePhoto() async throws -> UIImage {
        isCapturing = true
        defer { isCapturing = false }

        let mode = flashMode.avMode

        return try await withCheckedThrowingContinuation { continuation in
            self.captureContinuation = continuation
            sessionQueue.async { [self] in
                let settings = AVCapturePhotoSettings()
                if let device = videoInput?.device, device.hasFlash {
                    settings.flashMode = mode
                }
                settings.photoQualityPrioritization = .quality
                photoOutput.capturePhoto(with: settings, delegate: self)
            }
        }
    }
}

// MARK: - AVCapturePhotoCaptureDelegate

extension CameraService: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput,
                                 didFinishProcessingPhoto photo: AVCapturePhoto,
                                 error: Error?) {
        let result: Result<UIImage, Error>
        if let error {
            result = .failure(error)
        } else if let data = photo.fileDataRepresentation(),
                  let image = UIImage(data: data) {
            result = .success(image)
        } else {
            result = .failure(NSError(domain: "WaCamera", code: -10,
                                      userInfo: [NSLocalizedDescriptionKey: String(localized: "撮影データを取得できませんでした")]))
        }
        Task { @MainActor [weak self] in
            guard let self else { return }
            switch result {
            case .success(let image):
                self.lastCapturedImage = image
                self.captureContinuation?.resume(returning: image)
            case .failure(let error):
                self.captureContinuation?.resume(throwing: error)
            }
            self.captureContinuation = nil
        }
    }
}

// MARK: - AVCaptureVideoDataOutputSampleBufferDelegate

extension CameraService: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(_ output: AVCaptureOutput,
                                   didOutput sampleBuffer: CMSampleBuffer,
                                   from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let ci = CIImage(cvPixelBuffer: pixelBuffer)
        // ミラーリングと回転は AVCaptureConnection 側で処理されているため、ここではそのまま渡す。
        framePublisher.setFrame(ci, orientation: .up)
    }
}
