//
//  CropRenderer.swift
//  和カメラ - 比率切り出し (Phase 3)
//

import CoreGraphics
import UIKit

enum CropRenderer {
    /// 指定比率で中央を切り出す。original の場合は元画像を返す。
    nonisolated static func crop(_ image: UIImage, to ratio: ExportRatio) -> UIImage {
        guard let target = ratio.aspectRatio,
              let cg = image.cgImage else { return image }

        let imgW = CGFloat(cg.width)
        let imgH = CGFloat(cg.height)
        let currentRatio = imgW / imgH

        let cropRect: CGRect
        if currentRatio > target {
            // 横が広すぎる → 左右をカット
            let newW = imgH * target
            let x = (imgW - newW) / 2
            cropRect = CGRect(x: x, y: 0, width: newW, height: imgH)
        } else if currentRatio < target {
            // 縦が長すぎる → 上下をカット
            let newH = imgW / target
            let y = (imgH - newH) / 2
            cropRect = CGRect(x: 0, y: y, width: imgW, height: newH)
        } else {
            return image
        }

        guard let cropped = cg.cropping(to: cropRect) else { return image }
        return UIImage(cgImage: cropped, scale: image.scale, orientation: image.imageOrientation)
    }
}
