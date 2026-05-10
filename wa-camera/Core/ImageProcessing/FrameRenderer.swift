//
//  FrameRenderer.swift
//  和カメラ - フレームを画像に合成する (Phase 3)
//

import CoreGraphics
import Foundation
import UIKit

enum FrameRenderer {

    nonisolated static func render(_ image: UIImage, setting: FrameSetting) -> UIImage {
        switch setting.style {
        case .none:
            return image
        case .white:
            return drawBordered(image, borderColor: bg(setting, default: .white), sidePct: 0.045 * mult(setting), bottomExtraPct: 0.0)
        case .blackFilm:
            return drawBordered(image, borderColor: bg(setting, default: .black), sidePct: 0.04 * mult(setting), bottomExtraPct: 0.0)
        case .polaroid:
            return drawPolaroid(image, setting: setting)
        case .filmPrint:
            return drawFilmPrint(image, setting: setting)
        case .postcardJP:
            return drawPostcardJP(image, setting: setting)
        case .minimalJP:
            return drawMinimalJP(image, setting: setting)
        }
    }

    // MARK: - v1.6 Helpers

    /// 枠サイズ倍率（0.3〜3.0 にクランプして安全に保つ）。
    nonisolated private static func mult(_ s: FrameSetting) -> CGFloat {
        CGFloat(min(3.0, max(0.3, s.borderSizeMultiplier)))
    }

    /// 背景色オーバーライド or 既定色。
    nonisolated private static func bg(_ s: FrameSetting, default defaultColor: UIColor) -> UIColor {
        guard let hex = s.backgroundColorHex else { return defaultColor }
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        return UIColor(red: r, green: g, blue: b, alpha: 1)
    }

    /// v1.6 (R3-01): 背景色に対して見やすい前景色（暗背景なら明灰、明背景なら暗灰）を返す。
    /// 視感的輝度 (Rec.709) で 0.5 を境に二値判定。
    nonisolated private static func contrastingTextColor(on background: UIColor) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        background.getRed(&r, green: &g, blue: &b, alpha: &a)
        let luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b
        return luminance < 0.5
            ? UIColor(white: 0.92, alpha: 1)
            : UIColor(white: 0.20, alpha: 1)
    }

    // MARK: - Helpers

    private nonisolated static func drawBordered(_ image: UIImage,
                                     borderColor: UIColor,
                                     sidePct: CGFloat,
                                     bottomExtraPct: CGFloat) -> UIImage {
        let inner = image.size
        let side = inner.width * sidePct
        let outer = CGSize(width: inner.width + side * 2,
                           height: inner.height + side * 2 + inner.height * bottomExtraPct)
        let renderer = UIGraphicsImageRenderer(size: outer, format: .init(for: .init(displayScale: image.scale)))
        return renderer.image { ctx in
            borderColor.setFill()
            ctx.fill(CGRect(origin: .zero, size: outer))
            image.draw(in: CGRect(x: side, y: side, width: inner.width, height: inner.height))
        }
    }

    private nonisolated static func drawPolaroid(_ image: UIImage, setting: FrameSetting) -> UIImage {
        let caption = setting.caption
        let m = mult(setting)
        let inner = image.size
        let side = inner.width * 0.05 * m
        let bottom = inner.width * 0.20 * m
        let outer = CGSize(width: inner.width + side * 2,
                           height: inner.height + side + bottom)
        let renderer = UIGraphicsImageRenderer(size: outer, format: .init(for: .init(displayScale: image.scale)))
        let backgroundColor = bg(setting, default: UIColor(white: 0.97, alpha: 1))
        return renderer.image { ctx in
            backgroundColor.setFill()
            ctx.fill(CGRect(origin: .zero, size: outer))
            image.draw(in: CGRect(x: side, y: side, width: inner.width, height: inner.height))

            if !caption.isEmpty {
                let fontSize = max(14, inner.width * 0.04)
                let font = UIFont(name: "Caveat-Regular", size: fontSize) ?? UIFont.italicSystemFont(ofSize: fontSize)
                let attr: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: contrastingTextColor(on: backgroundColor)
                ]
                let str = NSAttributedString(string: caption, attributes: attr)
                let strSize = str.size()
                let origin = CGPoint(x: (outer.width - strSize.width) / 2,
                                     y: side + inner.height + (bottom - strSize.height) / 2)
                str.draw(at: origin)
            }
        }
    }

    private nonisolated static func drawFilmPrint(_ image: UIImage, setting: FrameSetting) -> UIImage {
        let m = mult(setting)
        let inner = image.size
        let side = inner.width * 0.035 * m
        let outer = CGSize(width: inner.width + side * 2,
                           height: inner.height + side * 2)
        let renderer = UIGraphicsImageRenderer(size: outer, format: .init(for: .init(displayScale: image.scale)))
        return renderer.image { ctx in
            bg(setting, default: UIColor(red: 0.96, green: 0.94, blue: 0.90, alpha: 1)).setFill()
            ctx.fill(CGRect(origin: .zero, size: outer))
            // 角丸の写真
            let rect = CGRect(x: side, y: side, width: inner.width, height: inner.height)
            let path = UIBezierPath(roundedRect: rect, cornerRadius: inner.width * 0.012)
            ctx.cgContext.saveGState()
            path.addClip()
            image.draw(in: rect)
            ctx.cgContext.restoreGState()
        }
    }

    private nonisolated static func drawPostcardJP(_ image: UIImage, setting: FrameSetting) -> UIImage {
        let caption = setting.caption
        let m = mult(setting)
        let inner = image.size
        let side = inner.width * 0.06 * m
        let right = inner.width * 0.18 * m  // 右側に縦書きキャプション帯
        let outer = CGSize(width: inner.width + side + right,
                           height: inner.height + side * 2)
        let renderer = UIGraphicsImageRenderer(size: outer, format: .init(for: .init(displayScale: image.scale)))
        let backgroundColor = bg(setting, default: UIColor(red: 0.96, green: 0.94, blue: 0.90, alpha: 1))
        return renderer.image { ctx in
            backgroundColor.setFill()
            ctx.fill(CGRect(origin: .zero, size: outer))
            image.draw(in: CGRect(x: side, y: side, width: inner.width, height: inner.height))

            // 金茶の細線
            UIColor(red: 0.72, green: 0.53, blue: 0.04, alpha: 0.9).setStroke()
            let line = UIBezierPath()
            line.move(to: CGPoint(x: side + inner.width + right * 0.45, y: side))
            line.addLine(to: CGPoint(x: side + inner.width + right * 0.45, y: side + inner.height))
            line.lineWidth = 1
            line.stroke()

            if !caption.isEmpty {
                drawVerticalText(caption,
                                 in: CGRect(x: side + inner.width + right * 0.55,
                                            y: side,
                                            width: right * 0.45,
                                            height: inner.height),
                                 fontSize: max(14, inner.width * 0.035),
                                 color: contrastingTextColor(on: backgroundColor))
            }
        }
    }

    private nonisolated static func drawMinimalJP(_ image: UIImage, setting: FrameSetting) -> UIImage {
        let m = mult(setting)
        let inner = image.size
        let side = inner.width * 0.025 * m
        let outer = CGSize(width: inner.width + side * 2,
                           height: inner.height + side * 2)
        let renderer = UIGraphicsImageRenderer(size: outer, format: .init(for: .init(displayScale: image.scale)))
        return renderer.image { ctx in
            bg(setting, default: UIColor(red: 0.06, green: 0.06, blue: 0.07, alpha: 1)).setFill()
            ctx.fill(CGRect(origin: .zero, size: outer))
            image.draw(in: CGRect(x: side, y: side, width: inner.width, height: inner.height))

            // 金線
            UIColor(red: 0.72, green: 0.53, blue: 0.04, alpha: 0.9).setStroke()
            let lineRect = CGRect(x: side, y: side, width: inner.width, height: inner.height)
                .insetBy(dx: -1, dy: -1)
            let path = UIBezierPath(rect: lineRect)
            path.lineWidth = 0.7
            path.stroke()
            _ = ctx
        }
    }

    /// 縦書きで文字を描く（日本語）
    private nonisolated static func drawVerticalText(_ text: String, in rect: CGRect, fontSize: CGFloat, color: UIColor = .darkGray) {
        guard !text.isEmpty else { return }
        let font = UIFont(name: "HiraMinProN-W6", size: fontSize)
            ?? UIFont.systemFont(ofSize: fontSize, weight: .semibold)
        let attr: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color
        ]
        var y = rect.minY
        for ch in text {
            let s = NSAttributedString(string: String(ch), attributes: attr)
            let size = s.size()
            let x = rect.midX - size.width / 2
            s.draw(at: CGPoint(x: x, y: y))
            y += size.height * 1.05
            if y > rect.maxY { break }
        }
    }
}
