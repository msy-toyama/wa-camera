//
//  ImageRenderer.swift
//  和カメラ - 高画質書き出し用の CIContext ラッパー
//

import CoreImage
import UIKit

enum ImageRenderer {
    /// アプリ全体で共有する CIContext。Metal を優先する。
    /// CIContext は thread-safe。
    nonisolated static let shared: CIContext = {
        if let device = MTLCreateSystemDefaultDevice() {
            return CIContext(mtlDevice: device, options: [
                .cacheIntermediates: false,
                .priorityRequestLow: false
            ])
        }
        return CIContext(options: [.useSoftwareRenderer: false])
    }()

    /// CIImage → UIImage（Sendable で渡せるよう CGImage 経由）
    nonisolated static func makeUIImage(from ciImage: CIImage,
                            scale: CGFloat = 1.0,
                            orientation: UIImage.Orientation = .up) -> UIImage? {
        guard let cg = shared.createCGImage(ciImage, from: ciImage.extent) else {
            return nil
        }
        return UIImage(cgImage: cg, scale: scale, orientation: orientation)
    }

    /// UIImage にプリセットを適用して新しい UIImage を返す（高画質パス）
    nonisolated static func render(_ image: UIImage, with input: FilterInput) -> UIImage {
        guard let cg = image.cgImage else { return image }
        let ci = CIImage(cgImage: cg)
        let output = FilterPipeline.applyForExport(ci, input: input)
        return makeUIImage(from: output, scale: image.scale, orientation: image.imageOrientation) ?? image
    }
}
