//
//  MetalCameraPreviewView.swift
//  和カメラ - リアルタイムフィルタを適用するプレビュー (Phase 2)
//

import AVFoundation
import CoreImage
import MetalKit
import os.lock
import SwiftUI
import UIKit

/// CameraService が出力する CIImage と、UI が選択中の FilterInput を
/// スレッドセーフに保持する軽量コンテナ。
/// - フレームは VideoDataOutput キューから書き込まれる
/// - フィルタ入力は MainActor から書き込まれる
/// - MTKView の draw メソッドが両方を読む
final class FramePublisher: @unchecked Sendable {
    private let lock = OSAllocatedUnfairLock<State>(initialState: State())

    private struct State {
        var image: CIImage?
        var orientation: CGImagePropertyOrientation = .up
        var filterInput: FilterInput? = nil
    }

    nonisolated func setFrame(_ image: CIImage, orientation: CGImagePropertyOrientation) {
        lock.withLock { state in
            state.image = image
            state.orientation = orientation
        }
    }

    nonisolated func setFilterInput(_ input: FilterInput) {
        lock.withLock { state in
            state.filterInput = input
        }
    }

    /// MTKView の draw から呼ばれる
    nonisolated func snapshot() -> (CIImage?, CGImagePropertyOrientation, FilterInput?) {
        lock.withLock { ($0.image, $0.orientation, $0.filterInput) }
    }
}

struct MetalCameraPreviewView: UIViewRepresentable {
    let publisher: FramePublisher

    func makeUIView(context: Context) -> MetalPreviewUIView {
        let view = MetalPreviewUIView()
        view.publisher = publisher
        return view
    }

    func updateUIView(_ uiView: MetalPreviewUIView, context: Context) {
        uiView.publisher = publisher
    }
}

final class MetalPreviewUIView: MTKView {
    var publisher: FramePublisher?

    private var ciContext: CIContext?
    private var commandQueue: MTLCommandQueue?

    init() {
        let device = MTLCreateSystemDefaultDevice()
        super.init(frame: .zero, device: device)
        setup()
    }

    required init(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        framebufferOnly = false
        autoResizeDrawable = true
        enableSetNeedsDisplay = false
        isPaused = false
        preferredFramesPerSecond = 30
        contentScaleFactor = traitCollection.displayScale > 0 ? traitCollection.displayScale : 2.0
        backgroundColor = .black
        clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        if let device {
            commandQueue = device.makeCommandQueue()
            ciContext = CIContext(mtlDevice: device, options: [
                .cacheIntermediates: false,
                .name: "wa.camera.preview"
            ])
        }
        delegate = self
    }
    override func didMoveToWindow() {
        super.didMoveToWindow()
        // \uff08window \u304c\u306a\u3044\u9593\u306f\u63cf\u753b\u3092\u6b62\u3081\u3066\u30d0\u30c3\u30c6\u30ea\u3092\u7bc0\u7d04\uff09
        isPaused = window == nil
    }
}

extension MetalPreviewUIView: MTKViewDelegate {
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable,
              let queue = commandQueue,
              let ci = ciContext,
              let buffer = queue.makeCommandBuffer() else { return }

        let drawableSize = view.drawableSize
        let snapshot = publisher?.snapshot()

        guard let raw = snapshot?.0 else {
            // 黒で塗る
            let clearImage = CIImage(color: .black)
                .cropped(to: CGRect(origin: .zero, size: drawableSize))
            ci.render(clearImage,
                      to: drawable.texture,
                      commandBuffer: buffer,
                      bounds: CGRect(origin: .zero, size: drawableSize),
                      colorSpace: CGColorSpaceCreateDeviceRGB())
            buffer.present(drawable)
            buffer.commit()
            return
        }

        let oriented = raw.oriented(snapshot?.1 ?? .up)
        let input = snapshot?.2 ?? FilterInput(preset: PresetCatalog.defaultPreset)
        let filtered = FilterPipeline.applyForPreview(oriented, input: input)

        let imageExtent = filtered.extent
        guard imageExtent.width > 0, imageExtent.height > 0 else {
            buffer.commit()
            return
        }
        // Aspect Fill
        let scale = max(drawableSize.width / imageExtent.width,
                        drawableSize.height / imageExtent.height)
        let scaled = filtered.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let scaledExtent = scaled.extent
        let dx = (drawableSize.width - scaledExtent.width) / 2 - scaledExtent.origin.x
        let dy = (drawableSize.height - scaledExtent.height) / 2 - scaledExtent.origin.y
        let centered = scaled.transformed(by: CGAffineTransform(translationX: dx, y: dy))

        ci.render(centered,
                  to: drawable.texture,
                  commandBuffer: buffer,
                  bounds: CGRect(origin: .zero, size: drawableSize),
                  colorSpace: CGColorSpaceCreateDeviceRGB())
        buffer.present(drawable)
        buffer.commit()
    }
}
