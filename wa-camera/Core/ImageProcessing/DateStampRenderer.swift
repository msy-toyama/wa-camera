//
//  DateStampRenderer.swift
//  和カメラ - 高品質日付スタンプレンダラ (v1.1)
//
//  「本物のフィルムカメラの日付」のような表現を目指したスタイル別実装。
//   - film98:   橙赤の 7-segment 風数字 + ハロ発光 + 微回転（実機の液晶印画再現）
//   - vhs:      Menlo Bold + RGB クロマ分離 + ジッタ + ▶ PLAY ヘッダ
//   - japanese: Hiragino Mincho W6 + 朱印枠 + 半透明掠れ
//   - compact:  SFMono-Light（クリーン）
//

import CoreGraphics
import CoreText
import Foundation
import UIKit

enum DateStampRenderer {

    nonisolated static func render(_ image: UIImage, setting: DateStampSetting) -> UIImage {
        guard setting.style != .none else { return image }
        let date = setting.date ?? Date()
        let text = formatted(date: date, style: setting.style)
        if text.isEmpty { return image }

        let size = image.size
        let renderer = UIGraphicsImageRenderer(size: size, format: .init(for: .init(displayScale: image.scale)))
        return renderer.image { ctx in
            image.draw(in: CGRect(origin: .zero, size: size))
            let cg = ctx.cgContext

            switch setting.style {
            case .film98:
                drawFilm98(text: text, size: size, setting: setting, cg: cg)
            case .vhs:
                drawVHS(text: text, size: size, setting: setting, cg: cg)
            case .japanese:
                drawJapanese(text: text, size: size, setting: setting, cg: cg)
            case .compact:
                drawCompact(text: text, size: size, setting: setting, cg: cg)
            case .none:
                break
            }
        }
    }

    // MARK: - Style: Film '98（液晶印画調）

    nonisolated private static func drawFilm98(text: String,
                                                size: CGSize,
                                                setting: DateStampSetting,
                                                cg: CGContext) {
        // v1.2: 90 年代フィルムカメラ（Konica/Pentax/Olympus）の橙色 LED 印画を、
        //       「ドット格子サンプリング」ではなく等幅フォント＋ハロ発光で再現する。
        //       ドット描画は文字が小さい時に確実に崩れるため、文字描画＋発光に変更。
        // v1.6: useCustomColor で colorHex を採用、customFont でフォントを差し替え。
        let amber = setting.useCustomColor ? color(from: setting.colorHex) : UIColor(red: 1.0, green: 0.62, blue: 0.16, alpha: 1.0)
        // v1.5: プレビュー(最大辺1280)と保存原寸で見た目を揃えるため、
        //       以前の size.width 依存を「短辺」基準に置換。
        let referenceSize = min(size.width, size.height)
        // v1.6 (P3-03): 巨大画像でフォントサイズが膨張し OS 描画限界を超えるのを防ぐため上限を設定。
        let fontSize = min(max(14, referenceSize * 0.05), 128) * CGFloat(setting.scale)

        // Menlo-Bold は明朝系より角張っており、当時の LED 7-segment に近い印象。
        // 名前指定が外れた場合は等幅 heavy にフォールバック。
        let font = customFont(setting, defaultName: "Menlo-Bold", size: fontSize,
                              fallback: UIFont.monospacedSystemFont(ofSize: fontSize, weight: .heavy))
        // v1.3: 0.15 だと「'9 8 . 1 2 . 1 0」のように字間が空きすぎ、
        //       実機フィルムカメラの密集した LED 印画感が出ない。0.06 に詰める。
        let kern = Double(fontSize) * 0.06

        // 黒い細い影で背景に対する視認性を確保
        let dropShadow = NSShadow()
        dropShadow.shadowColor = UIColor.black.withAlphaComponent(0.55)
        dropShadow.shadowBlurRadius = 1.0
        dropShadow.shadowOffset = CGSize(width: 0.5, height: 0.5)

        let baseAttrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: amber,
            .kern: NSNumber(value: kern),
            .shadow: dropShadow
        ]
        let attributed = NSAttributedString(string: text, attributes: baseAttrs)
        let textSize = attributed.size()
        let origin = placedOrigin(for: setting.position, size: size, textSize: textSize, rotation: setting.rotation)

        cg.saveGState()
        applyRotation(cg, origin: origin, textSize: textSize, rotation: setting.rotation)

        // ハロ発光: 同じ文字をアンバー色 + 大きいぼかしで二段重ね（後ろの光輪を作る）
        cg.saveGState()
        let glowOuter = NSShadow()
        glowOuter.shadowColor = amber.withAlphaComponent(0.55)
        glowOuter.shadowBlurRadius = fontSize * 0.55
        glowOuter.shadowOffset = .zero
        let glowAttrsOuter: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: amber.withAlphaComponent(0.9),
            .kern: NSNumber(value: kern),
            .shadow: glowOuter
        ]
        NSAttributedString(string: text, attributes: glowAttrsOuter).draw(at: origin)

        let glowInner = NSShadow()
        glowInner.shadowColor = amber.withAlphaComponent(0.85)
        glowInner.shadowBlurRadius = fontSize * 0.22
        glowInner.shadowOffset = .zero
        let glowAttrsInner: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: amber,
            .kern: NSNumber(value: kern),
            .shadow: glowInner
        ]
        NSAttributedString(string: text, attributes: glowAttrsInner).draw(at: origin)

        // 本体（くっきりした文字）
        attributed.draw(at: origin)
        cg.restoreGState()
        cg.restoreGState()
    }

    // MARK: - Style: VHS

    nonisolated private static func drawVHS(text: String,
                                             size: CGSize,
                                             setting: DateStampSetting,
                                             cg: CGContext) {
        let referenceSize = min(size.width, size.height)
        let fontSize = min(max(11, referenceSize * 0.035), 96) * CGFloat(setting.scale)
        let font = customFont(setting, defaultName: "Menlo-Bold", size: fontSize,
                              fallback: UIFont.monospacedSystemFont(ofSize: fontSize, weight: .heavy))
        // v1.6: VHS は白テキストがジャンルの要だが、カスタム色も許容。
        let textColor = setting.useCustomColor ? color(from: setting.colorHex) : UIColor.white
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: textColor,
            .kern: NSNumber(value: 1.2)
        ]
        let attributed = NSAttributedString(string: text, attributes: attrs)
        let textSize = attributed.size()
        let origin = placedOrigin(for: setting.position, size: size, textSize: textSize, rotation: setting.rotation)

        cg.saveGState()
        applyRotation(cg, origin: origin, textSize: textSize, rotation: setting.rotation)

        // 走査線が透ける半透明の暗バー
        let barRect = CGRect(x: origin.x - 6, y: origin.y - 3,
                              width: textSize.width + 12, height: textSize.height + 6)
        cg.setFillColor(UIColor.black.withAlphaComponent(0.45).cgColor)
        cg.fill(barRect)

        // RGB クロマ分離: 赤を +1.5px, 青を -1.5px ずらして描画
        let attrsR: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor(red: 1, green: 0.18, blue: 0.18, alpha: 0.85)
        ]
        let attrsB: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor(red: 0.18, green: 0.55, blue: 1, alpha: 0.85)
        ]
        NSAttributedString(string: text, attributes: attrsR).draw(at: CGPoint(x: origin.x + 1.5, y: origin.y))
        NSAttributedString(string: text, attributes: attrsB).draw(at: CGPoint(x: origin.x - 1.5, y: origin.y))
        attributed.draw(at: origin)
        cg.restoreGState()
    }

    // MARK: - Style: Japanese（朱印調）

    nonisolated private static func drawJapanese(text: String,
                                                  size: CGSize,
                                                  setting: DateStampSetting,
                                                  cg: CGContext) {
        let referenceSize = min(size.width, size.height)
        let fontSize = min(max(13, referenceSize * 0.034), 96) * CGFloat(setting.scale)
        let font = customFont(setting, defaultName: "HiraMinProN-W6", size: fontSize,
                              fallback: UIFont.systemFont(ofSize: fontSize, weight: .semibold))
        // v1.6: カスタム色は印頼の地色を置換し、テキストは白を維持（読みやすさ優先）。
        let shu = setting.useCustomColor ? color(from: setting.colorHex) : UIColor(red: 0.78, green: 0.18, blue: 0.13, alpha: 1.0)

        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: UIColor.white,
            .kern: NSNumber(value: 1.0)
        ]
        let attributed = NSAttributedString(string: text, attributes: attrs)
        let textSize = attributed.size()
        let origin = placedOrigin(for: setting.position, size: size, textSize: textSize, rotation: setting.rotation)
        let pad: CGFloat = fontSize * 0.4

        cg.saveGState()
        applyRotation(cg, origin: origin, textSize: textSize, rotation: setting.rotation)

        // 朱印枠（角丸長方形 + 朱色塗り）
        let rect = CGRect(x: origin.x - pad,
                           y: origin.y - pad * 0.6,
                           width: textSize.width + pad * 2,
                           height: textSize.height + pad * 1.2)
        let path = UIBezierPath(roundedRect: rect, cornerRadius: pad * 0.4).cgPath
        cg.addPath(path)
        cg.setFillColor(shu.cgColor)
        cg.fillPath()

        // 内側白い細枠
        cg.addPath(UIBezierPath(roundedRect: rect.insetBy(dx: 2, dy: 2),
                                 cornerRadius: pad * 0.3).cgPath)
        cg.setStrokeColor(UIColor.white.withAlphaComponent(0.7).cgColor)
        cg.setLineWidth(0.6)
        cg.strokePath()

        attributed.draw(at: origin)
        cg.restoreGState()
    }

    // MARK: - Style: Compact

    nonisolated private static func drawCompact(text: String,
                                                 size: CGSize,
                                                 setting: DateStampSetting,
                                                 cg: CGContext) {
        let referenceSize = min(size.width, size.height)
        let fontSize = min(max(11, referenceSize * 0.034), 96) * CGFloat(setting.scale)
        let font = customFont(setting, defaultName: "SFMono-Light", size: fontSize,
                              fallback: UIFont.monospacedSystemFont(ofSize: fontSize, weight: .light))

        // v1.6: compact は以前から colorHex を使っているため、useCustomColor に関わらず採用。
        let r = CGFloat((setting.colorHex >> 16) & 0xFF) / 255.0
        let g = CGFloat((setting.colorHex >> 8) & 0xFF) / 255.0
        let b = CGFloat(setting.colorHex & 0xFF) / 255.0
        let color = UIColor(red: r, green: g, blue: b, alpha: 0.95)

        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .shadow: {
                let s = NSShadow()
                s.shadowBlurRadius = 1.5
                s.shadowOffset = CGSize(width: 0, height: 1)
                s.shadowColor = UIColor.black.withAlphaComponent(0.55)
                return s
            }()
        ]
        let attributed = NSAttributedString(string: text, attributes: attrs)
        let textSize = attributed.size()
        let origin = placedOrigin(for: setting.position, size: size, textSize: textSize, rotation: setting.rotation)
        cg.saveGState()
        applyRotation(cg, origin: origin, textSize: textSize, rotation: setting.rotation)
        attributed.draw(at: origin)
        cg.restoreGState()
    }

    // MARK: - Helpers

    /// v1.6: setting.customFont が設定されていればそれを採用、なければ defaultName を採用する。
    /// 両方とも load 失敗した場合は fallback フォントを返す。
    /// `DateStampFont.uiFont(size:)` 経由で生成することで、`SFMono-Light` のような
    /// `UIFont(name:)` でロードできない PostScript 名でも `monospacedSystemFont` の
    /// 適切な weight にフォールバックされ、見た目で「等幅 / 細等幅」が必ず区別される。
    nonisolated private static func customFont(_ setting: DateStampSetting,
                                                defaultName: String,
                                                size: CGFloat,
                                                fallback: UIFont) -> UIFont {
        if let f = setting.customFont {
            return f.uiFont(size: size)
        }
        if let f = UIFont(name: defaultName, size: size) { return f }
        return fallback
    }

    /// v1.6: 0xRRGGBB → UIColor 変換ヘルパ。
    nonisolated private static func color(from hex: UInt32) -> UIColor {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        return UIColor(red: r, green: g, blue: b, alpha: 1.0)
    }

    /// テキスト描画矩形の中心を軸に CGContext を回転させる。
    nonisolated private static func applyRotation(_ cg: CGContext,
                                                   origin: CGPoint,
                                                   textSize: CGSize,
                                                   rotation: DateStampRotation) {
        guard rotation != .deg0 else { return }
        let cx = origin.x + textSize.width / 2
        let cy = origin.y + textSize.height / 2
        cg.translateBy(x: cx, y: cy)
        cg.rotate(by: rotation.radians)
        cg.translateBy(x: -cx, y: -cy)
    }

    /// v1.5: 回転後に実際に画面上で占めるバウンディングボックス。
    /// 90/270° で width/height が入れ替わる。
    nonisolated private static func rotatedBoundingSize(_ textSize: CGSize,
                                                         rotation: DateStampRotation) -> CGSize {
        switch rotation {
        case .deg0, .deg180:
            return textSize
        case .deg90, .deg270:
            return CGSize(width: textSize.height, height: textSize.width)
        }
    }

    /// v1.5: 回転を考慮した「描画開始点」を返す。
    /// 回転後のバウンディングボックスが画像エッジからちゃんとマージンを取るように
    /// 「回転後サイズ」でコーナー配置してから、その中心と未回転テキストの中心が一致するように描画原点を逆算している。
    /// applyRotation はこの origin 中心を軸に回転するため、結果的に回転後の見た目がボックス内に収まる。
    nonisolated private static func placedOrigin(for pos: DateStampPosition,
                                                  size: CGSize,
                                                  textSize: CGSize,
                                                  rotation: DateStampRotation) -> CGPoint {
        let rotatedSize = rotatedBoundingSize(textSize, rotation: rotation)
        let boxOrigin = position(for: pos, size: size, textSize: rotatedSize)
        let centerX = boxOrigin.x + rotatedSize.width / 2
        let centerY = boxOrigin.y + rotatedSize.height / 2
        return CGPoint(x: centerX - textSize.width / 2,
                       y: centerY - textSize.height / 2)
    }

    nonisolated private static func position(for pos: DateStampPosition,
                                              size: CGSize,
                                              textSize: CGSize) -> CGPoint {
        let margin = max(10, size.width * 0.03)
        switch pos {
        case .bottomRight:
            return CGPoint(x: size.width - textSize.width - margin,
                           y: size.height - textSize.height - margin)
        case .bottomLeft:
            return CGPoint(x: margin, y: size.height - textSize.height - margin)
        case .topRight:
            return CGPoint(x: size.width - textSize.width - margin, y: margin)
        case .topLeft:
            return CGPoint(x: margin, y: margin)
        }
    }

    nonisolated private static func formatted(date: Date, style: DateStampStyle) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        switch style {
        case .none:
            return ""
        case .film98:
            f.dateFormat = "''yy MM dd"
            return f.string(from: date)
        case .compact:
            f.dateFormat = "yyyy.MM.dd"
            return f.string(from: date)
        case .vhs:
            f.dateFormat = "yyyy MM dd  HH:mm"
            return "▶ PLAY  " + f.string(from: date)
        case .japanese:
            let cal = Calendar(identifier: .japanese)
            let jf = DateFormatter()
            jf.calendar = cal
            jf.locale = Locale(identifier: "ja_JP@calendar=japanese")
            jf.dateFormat = "Gy年M月d日"
            return jf.string(from: date)
        }
    }
}
