//
//  FrameSetting.swift
//  和カメラ - フレーム設定 (Phase 3)
//

import Foundation
import SwiftUI

enum FrameStyle: String, CaseIterable, Codable, Sendable, Identifiable {
    case none
    case white       // 白フチ（写真集風）
    case polaroid    // ポラロイド（下が太い）
    case filmPrint   // フィルムプリント（角丸+ライト)
    case blackFilm   // 黒フチ
    case postcardJP  // 和の絵葉書（縦書きキャプション欄）
    case minimalJP   // ミニマル和（細い金線）

    var id: String { rawValue }

    var displayNameJa: String {
        switch self {
        case .none: return "なし"
        case .white: return "白"
        case .polaroid: return "ポラロイド"
        case .filmPrint: return "フィルム"
        case .blackFilm: return "黒フィルム"
        case .postcardJP: return "和絵葉書"
        case .minimalJP: return "ミニマル和"
        }
    }

    /// String catalog 用のローカライズキー
    var displayNameKey: String { displayNameJa }

    var displayNameKeyAsLocalized: LocalizedStringKey { LocalizedStringKey(displayNameJa) }
}

struct FrameSetting: Codable, Equatable, Sendable {
    var style: FrameStyle = .none
    /// キャプション（postcardJP / polaroid 等で使用）。空文字なら省略。
    var caption: String = ""
    /// v1.6: 枠サイズ倍率。1.0 が既定。0.5〜2.0 まで調整可能。
    var borderSizeMultiplier: Double = 1.0
    /// v1.6: 額の背景色オーバーライド（0xRRGGBB）。nil ならスタイル既定色。
    var backgroundColorHex: UInt32? = nil

    nonisolated static let none = FrameSetting(style: .none)

    // MARK: - Codable (v1.6: 後方互換)

    private enum CodingKeys: String, CodingKey {
        case style, caption, borderSizeMultiplier, backgroundColorHex
    }

    init(style: FrameStyle = .none,
         caption: String = "",
         borderSizeMultiplier: Double = 1.0,
         backgroundColorHex: UInt32? = nil) {
        self.style = style
        self.caption = caption
        self.borderSizeMultiplier = borderSizeMultiplier
        self.backgroundColorHex = backgroundColorHex
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.style                = try c.decodeIfPresent(FrameStyle.self, forKey: .style)                ?? .none
        self.caption              = try c.decodeIfPresent(String.self,     forKey: .caption)              ?? ""
        // v1.6 (R1-02): UI スライダーと同謀の範囲に clamp。
        let rawMult               = try c.decodeIfPresent(Double.self,     forKey: .borderSizeMultiplier) ?? 1.0
        self.borderSizeMultiplier = min(2.0, max(0.5, rawMult))
        self.backgroundColorHex   = try c.decodeIfPresent(UInt32.self,     forKey: .backgroundColorHex)
    }
}
