//
//  PresetThumbnailService.swift
//  和カメラ - プリセット/フレームの視覚的サムネイル生成 (v1.1)
//
//  ユーザー要望: プリセットとフレームを視覚的に選択できるようにする。
//  プログラム生成のリファレンス画像にプリセット/フレームを適用した
//  192x192 サムネイルを生成・キャッシュする。
//

import CoreGraphics
import CoreImage
import Foundation
import UIKit

@MainActor
@Observable
final class PresetThumbnailService {
    static let shared = PresetThumbnailService()

    /// preset.id → サムネイル
    private(set) var presetThumbnails: [String: UIImage] = [:]
    /// frame style → サムネイル
    private(set) var frameThumbnails: [FrameStyle: UIImage] = [:]
    /// date stamp style → サムネイル
    private(set) var dateThumbnails: [DateStampStyle: UIImage] = [:]

    private init() {
        Task.detached(priority: .utility) { [weak self] in
            await self?.generateAll()
        }
    }

    private func generateAll() async {
        let reference = Self.makeReferenceImage(size: CGSize(width: 384, height: 384))

        // 1. プリセット
        for preset in PresetCatalog.all {
            let img = await Task.detached(priority: .utility) {
                Self.applyPreset(preset, to: reference)
            }.value
            presetThumbnails[preset.id] = img
        }

        // 2. フレーム（プレーンな素材にフレームだけかける）
        let frameSource = Self.cropSquare(reference, side: 256)
        for style in FrameStyle.allCases {
            let img = await Task.detached(priority: .utility) {
                FrameRenderer.render(frameSource, setting: FrameSetting(style: style))
            }.value
            frameThumbnails[style] = img
        }

        // 3. 日付スタンプ
        let dateSource = Self.cropSquare(reference, side: 256)
        for style in DateStampStyle.allCases {
            let setting = DateStampSetting(style: style,
                                           position: .bottomRight,
                                           date: Date(),
                                           scale: 1.0)
            let img = await Task.detached(priority: .utility) {
                DateStampRenderer.render(dateSource, setting: setting)
            }.value
            dateThumbnails[style] = img
        }
    }

    // MARK: - Reference image

    /// 共通リファレンス画像。Pic/DSC01712.JPG を中心正方形にクロップして使用。
    /// バンドル内に画像が見つからない場合は和柄グラデーションへフォールバック。
    nonisolated static func makeReferenceImage(size: CGSize) -> UIImage {
        if let bundled = loadBundledReference(size: size) {
            return bundled
        }
        return makeFallbackReferenceImage(size: size)
    }

    private nonisolated static func loadBundledReference(size: CGSize) -> UIImage? {
        // fileSystemSynchronizedGroups により Pic/ 以下はバンドルにコピーされる。
        // サブディレクトリあり/なし両方を試行（Xcode のフラット化挙動の差を吸収）。
        let candidates: [URL?] = [
            Bundle.main.url(forResource: "DSC01712", withExtension: "JPG", subdirectory: "Pic"),
            Bundle.main.url(forResource: "DSC01712", withExtension: "jpg", subdirectory: "Pic"),
            Bundle.main.url(forResource: "DSC01712", withExtension: "JPG"),
            Bundle.main.url(forResource: "DSC01712", withExtension: "jpg")
        ]
        guard let url = candidates.compactMap({ $0 }).first,
              let data = try? Data(contentsOf: url),
              let image = UIImage(data: data) else {
            return nil
        }
        return centerCropAndResize(image, target: size)
    }

    /// 中心から正方形クロップした上で target サイズへリサイズ。
    private nonisolated static func centerCropAndResize(_ image: UIImage, target: CGSize) -> UIImage {
        let cg = image.cgImage
        // CGImage が取れない場合は draw でリサイズのみ
        guard let cg else {
            let r = UIGraphicsImageRenderer(size: target)
            return r.image { _ in image.draw(in: CGRect(origin: .zero, size: target)) }
        }
        // EXIF 回転を適用してから正方形クロップ
        let oriented = UIImage(cgImage: cg, scale: image.scale, orientation: image.imageOrientation)
        let w = oriented.size.width
        let h = oriented.size.height
        let side = min(w, h)
        let originX = (w - side) * 0.5
        let originY = (h - side) * 0.5
        let renderer = UIGraphicsImageRenderer(size: target)
        return renderer.image { _ in
            // 回転を反映するため UIImage.draw を使い、ソース矩形は中心 side×side
            let scale = target.width / side
            let drawW = w * scale
            let drawH = h * scale
            let drawX = -originX * scale
            let drawY = -originY * scale
            oriented.draw(in: CGRect(x: drawX, y: drawY, width: drawW, height: drawH))
        }
    }

    /// バンドル画像が無い時のフォールバック（和柄グラデーション）。
    private nonisolated static func makeFallbackReferenceImage(size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let cg = ctx.cgContext

            // 背景: 朱→金 のグラデ
            let colors = [
                UIColor(red: 0.92, green: 0.32, blue: 0.18, alpha: 1).cgColor,  // 朱
                UIColor(red: 0.96, green: 0.74, blue: 0.36, alpha: 1).cgColor,  // 金茶
                UIColor(red: 0.98, green: 0.92, blue: 0.78, alpha: 1).cgColor   // 生成り
            ]
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                      colors: colors as CFArray,
                                      locations: [0, 0.55, 1])!
            cg.drawLinearGradient(gradient,
                                  start: CGPoint(x: 0, y: 0),
                                  end: CGPoint(x: size.width, y: size.height),
                                  options: [])

            // 中央の白い円（被写体）
            let radius = min(size.width, size.height) * 0.30
            let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            cg.setFillColor(UIColor(white: 1.0, alpha: 0.92).cgColor)
            cg.fillEllipse(in: CGRect(x: center.x - radius,
                                       y: center.y - radius,
                                       width: radius * 2, height: radius * 2))

            // 朱の円弧（和柄っぽさ）
            cg.setStrokeColor(UIColor(red: 0.85, green: 0.20, blue: 0.16, alpha: 0.55).cgColor)
            cg.setLineWidth(size.width * 0.014)
            cg.strokeEllipse(in: CGRect(x: center.x - radius * 1.35,
                                         y: center.y - radius * 1.35,
                                         width: radius * 2.7, height: radius * 2.7))

            // 緑（緑の発色も見えるよう）
            cg.setFillColor(UIColor(red: 0.36, green: 0.55, blue: 0.40, alpha: 0.82).cgColor)
            cg.fill(CGRect(x: 0, y: size.height * 0.78,
                           width: size.width, height: size.height * 0.22))

            // 黒の三角（暗部の階調確認用）
            cg.setFillColor(UIColor(white: 0.05, alpha: 1).cgColor)
            cg.move(to: CGPoint(x: size.width * 0.78, y: size.height * 0.78))
            cg.addLine(to: CGPoint(x: size.width, y: size.height * 0.78))
            cg.addLine(to: CGPoint(x: size.width, y: size.height))
            cg.closePath()
            cg.fillPath()
        }
    }

    nonisolated static func cropSquare(_ image: UIImage, side: CGFloat) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side))
        return renderer.image { _ in
            image.draw(in: CGRect(x: 0, y: 0, width: side, height: side))
        }
    }

    // MARK: - Preset application

    nonisolated static func applyPreset(_ preset: CameraPreset, to source: UIImage) -> UIImage {
        let input = FilterInput(preset: preset)
        return ImageRenderer.render(source, with: input)
    }
}
