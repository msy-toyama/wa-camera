//
//  DateStampSetting.swift
//  和カメラ - 日付スタンプ設定 (Phase 3)
//

import Foundation
import SwiftUI
import UIKit

enum DateStampStyle: String, CaseIterable, Codable, Sendable, Identifiable {
    case none      // 表示しない
    case film98    // '98 11 22 形式
    case compact   // 1998.11.22
    case vhs       // PLAY ▶ 1998 11 22
    case japanese  // 平成10年11月22日

    var id: String { rawValue }

    var displayNameJa: String {
        switch self {
        case .none: return "なし"
        case .film98: return "フィルム'98"
        case .compact: return "コンパクト"
        case .vhs: return "VHS"
        case .japanese: return "和暦"
        }
    }

    var displayNameKey: String { displayNameJa }

    var displayNameKeyAsLocalized: LocalizedStringKey { LocalizedStringKey(displayNameKey) }
}

enum DateStampPosition: String, CaseIterable, Codable, Sendable, Identifiable {
    case bottomRight, bottomLeft, topRight, topLeft
    var id: String { rawValue }
    var displayNameJa: String {
        switch self {
        case .bottomRight: return "右下"
        case .bottomLeft: return "左下"
        case .topRight: return "右上"
        case .topLeft: return "左上"
        }
    }

    var displayNameKey: String { displayNameJa }

    var displayNameKeyAsLocalized: LocalizedStringKey { LocalizedStringKey(displayNameJa) }
}

/// 日付スタンプの回転角度（v1.4）。テキスト描画矩形の中心を軸に回転する。
enum DateStampRotation: String, CaseIterable, Codable, Sendable, Identifiable {
    case deg0, deg90, deg180, deg270

    var id: String { rawValue }

    var displayNameJa: String {
        switch self {
        case .deg0:   return "0°"
        case .deg90:  return "90°"
        case .deg180: return "180°"
        case .deg270: return "270°"
        }
    }

    var displayNameKey: String { displayNameJa }
    var displayNameKeyAsLocalized: LocalizedStringKey { LocalizedStringKey(displayNameJa) }

    /// CoreGraphics 用ラジアン。CG は y 軸下向きなので、見た目の時計回り回転に合わせる。
    var radians: CGFloat {
        switch self {
        case .deg0:   return 0
        case .deg90:  return .pi / 2
        case .deg180: return .pi
        case .deg270: return 3 * .pi / 2
        }
    }
}

/// v1.6: 日付スタンプのフォントカスタマイズ用プリセット。
/// nil（未指定）の場合は各スタイルの既定フォントを使用する。
enum DateStampFont: String, CaseIterable, Codable, Sendable, Identifiable {
    case menlo       // 等幅(Menlo-Bold) — フィルム/ハイテク調
    case sfMono      // 等幅細身(SFMono-Light) — クリーン
    case hiraMin     // 明朝(HiraMinProN-W6) — 和風
    case hiraSans    // 角ゴ(HiraginoSans-W6) — モダン和文
    case helvetica   // Helvetica-Bold — 国際的

    var id: String { rawValue }

    var fontName: String {
        switch self {
        case .menlo:     return "Menlo-Bold"
        case .sfMono:    return "SFMono-Light"
        case .hiraMin:   return "HiraMinProN-W6"
        case .hiraSans:  return "HiraginoSans-W6"
        case .helvetica: return "Helvetica-Bold"
        }
    }

    /// v1.6: 実際に描画に使う UIFont を返す。
    /// 重要: `SFMono-Light` は Apple の private フォント名で `UIFont(name:)` では
    /// ロードできないため、その場合は `monospacedSystemFont(weight:.light)` で
    /// 「等幅 (Menlo-Bold)」と「細等幅」が見た目で区別できるよう保証する。
    func uiFont(size: CGFloat) -> UIFont {
        switch self {
        case .menlo:
            return UIFont(name: "Menlo-Bold", size: size)
                ?? .monospacedSystemFont(ofSize: size, weight: .heavy)
        case .sfMono:
            // SFMono-Light をロードしても `Menlo` にフォールバックされるため、
            // 明示的に system monospaced light を使うと「細い」見た目が保証される。
            return .monospacedSystemFont(ofSize: size, weight: .light)
        case .hiraMin:
            return UIFont(name: "HiraMinProN-W6", size: size)
                ?? UIFont(name: "HiraMinProN-W3", size: size)
                ?? .systemFont(ofSize: size, weight: .semibold)
        case .hiraSans:
            return UIFont(name: "HiraginoSans-W6", size: size)
                ?? UIFont(name: "HiraKakuProN-W6", size: size)
                ?? .systemFont(ofSize: size, weight: .semibold)
        case .helvetica:
            return UIFont(name: "Helvetica-Bold", size: size)
                ?? .systemFont(ofSize: size, weight: .bold)
        }
    }

    var displayNameJa: String {
        switch self {
        case .menlo:     return "等幅"
        case .sfMono:    return "細等幅"
        case .hiraMin:   return "明朝"
        case .hiraSans:  return "角ゴ"
        case .helvetica: return "欧文"
        }
    }

    var displayNameKey: String { displayNameJa }
    var displayNameKeyAsLocalized: LocalizedStringKey { LocalizedStringKey(displayNameJa) }
}

struct DateStampSetting: Codable, Equatable, Sendable {
    var style: DateStampStyle = .none
    var position: DateStampPosition = .bottomRight
    /// 文字の向き（v1.4 で追加。既存データは default の deg0）
    var rotation: DateStampRotation = .deg0
    /// 撮影日時。nil なら現在時刻を使う。
    var date: Date? = nil
    /// 1.0 が標準サイズ。0.5〜1.5 まで調整可能。
    var scale: Double = 1.0
    /// カラー（0xRRGGBB 形式）
    var colorHex: UInt32 = 0xFF7E33  // オレンジ寄りの定番色
    /// v1.6: true のとき `colorHex` を全スタイルで適用する。false（既定）はスタイル既定色（compact のみ colorHex を使う旧挙動）。
    var useCustomColor: Bool = false
    /// v1.6: フォントカスタム。nil なら各スタイルの既定フォントを使用。
    var customFont: DateStampFont? = nil

    nonisolated static let none = DateStampSetting(style: .none)

    var color: Color {
        Color(red: Double((colorHex >> 16) & 0xFF) / 255.0,
              green: Double((colorHex >> 8) & 0xFF) / 255.0,
              blue: Double(colorHex & 0xFF) / 255.0)
    }

    // MARK: - Codable (v1.4: rotation 追加分 / v1.6: useCustomColor / customFont の後方互換)

    private enum CodingKeys: String, CodingKey {
        case style, position, rotation, date, scale, colorHex, useCustomColor, customFont
    }

    init(style: DateStampStyle = .none,
         position: DateStampPosition = .bottomRight,
         rotation: DateStampRotation = .deg0,
         date: Date? = nil,
         scale: Double = 1.0,
         colorHex: UInt32 = 0xFF7E33,
         useCustomColor: Bool = false,
         customFont: DateStampFont? = nil) {
        self.style = style
        self.position = position
        self.rotation = rotation
        self.date = date
        self.scale = scale
        self.colorHex = colorHex
        self.useCustomColor = useCustomColor
        self.customFont = customFont
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.style          = try c.decodeIfPresent(DateStampStyle.self,    forKey: .style)          ?? .none
        self.position       = try c.decodeIfPresent(DateStampPosition.self, forKey: .position)       ?? .bottomRight
        self.rotation       = try c.decodeIfPresent(DateStampRotation.self, forKey: .rotation)       ?? .deg0
        self.date           = try c.decodeIfPresent(Date.self,              forKey: .date)
        // v1.6 (R1-01): 破損データや 0/負値で fontSize=0 にならないよう clamp。
        let rawScale        = try c.decodeIfPresent(Double.self,            forKey: .scale)          ?? 1.0
        self.scale          = min(1.5, max(0.5, rawScale))
        self.colorHex       = try c.decodeIfPresent(UInt32.self,            forKey: .colorHex)       ?? 0xFF7E33
        self.useCustomColor = try c.decodeIfPresent(Bool.self,              forKey: .useCustomColor) ?? false
        self.customFont     = try c.decodeIfPresent(DateStampFont.self,     forKey: .customFont)
    }
}
