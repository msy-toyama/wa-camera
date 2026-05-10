//
//  PermissionManager.swift
//  和カメラ - カメラ・写真ライブラリの権限管理
//

import AVFoundation
import Photos

@MainActor
@Observable
final class PermissionManager {
    enum CameraStatus { case unknown, denied, authorized }
    enum PhotoStatus { case unknown, denied, authorized }

    var cameraStatus: CameraStatus = .unknown
    var photoStatus: PhotoStatus = .unknown

    init() {
        refresh()
    }

    func refresh() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: cameraStatus = .authorized
        case .denied, .restricted: cameraStatus = .denied
        case .notDetermined: cameraStatus = .unknown
        @unknown default: cameraStatus = .unknown
        }

        switch PHPhotoLibrary.authorizationStatus(for: .addOnly) {
        case .authorized, .limited: photoStatus = .authorized
        case .denied, .restricted: photoStatus = .denied
        case .notDetermined: photoStatus = .unknown
        @unknown default: photoStatus = .unknown
        }
    }

    @discardableResult
    func requestCamera() async -> Bool {
        if cameraStatus == .authorized { return true }
        let granted = await AVCaptureDevice.requestAccess(for: .video)
        cameraStatus = granted ? .authorized : .denied
        return granted
    }

    @discardableResult
    func requestPhotoLibraryAddOnly() async -> Bool {
        if photoStatus == .authorized { return true }
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        let granted = (status == .authorized || status == .limited)
        photoStatus = granted ? .authorized : .denied
        return granted
    }
}
