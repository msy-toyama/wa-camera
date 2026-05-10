//
//  CameraPreset.swift
//  和カメラ - プリセット定義 v1.1
//

import Foundation

enum PresetCategory: String, Codable, Sendable, CaseIterable {
    case reiwa, heisei, showa, taisho, vhs, film
}

/// プリセット固有の追加効果
struct PresetEffects: Codable, Equatable, Sendable {
    /// シャープネス強化（CISharpenLuminance）。CCD/Cyber-shot 表現用。
    var sharpen: Double = 0
    /// ブルーム発光量（CIBloom）。夜景/夏祭り用。
    var bloom: Double = 0
    /// VHS 用の水平ジッタ（0...1）
    var horizontalJitter: Double = 0
    /// デュオトーン（モノクロ→2色マッピング）有効化。大正浪漫用。
    var duotoneEnabled: Bool = false
    /// デュオトーン暗部色（0xRRGGBB）
    var duotoneShadowHex: UInt32 = 0x121212
    /// デュオトーン明部色（0xRRGGBB）
    var duotoneHighlightHex: UInt32 = 0xC8A560
    /// 紙テクスチャ強度（0...1）。プログラム生成のノイズパターンを overlay で乗せる。
    var paperTexture: Double = 0
    /// R チャンネル増幅（昭和/平成の発色用、1.0 が中立）
    var redBoost: Double = 1.0
    /// G チャンネル増幅
    var greenBoost: Double = 1.0
    /// B チャンネル増幅
    var blueBoost: Double = 1.0
    /// ライトリーク量（0...1）。フィルム端のオレンジ漏れ光を画面右上に乗せる。
    var lightLeak: Double = 0
    /// 色収差（紫フリンジ）強度（0...1）。安レンズ・CCD 表現用に R/B チャネルを微妙にずらす。
    var chromaticAberration: Double = 0

    nonisolated static let none = PresetEffects()
}

struct CameraPreset: Identifiable, Codable, Equatable, Sendable {
    let id: String
    let displayNameJa: String
    let displayNameEn: String
    let category: PresetCategory
    let isPro: Bool
    let adjustment: ImageAdjustment
    let grain: GrainSetting
    let blur: BlurSetting
    let vhs: VHSSetting?
    let effects: PresetEffects

    init(id: String,
         displayNameJa: String,
         displayNameEn: String,
         category: PresetCategory,
         isPro: Bool,
         adjustment: ImageAdjustment = .identity,
         grain: GrainSetting = .none,
         blur: BlurSetting = .none,
         vhs: VHSSetting? = nil,
         effects: PresetEffects = .none) {
        self.id = id
        self.displayNameJa = displayNameJa
        self.displayNameEn = displayNameEn
        self.category = category
        self.isPro = isPro
        self.adjustment = adjustment
        self.grain = grain
        self.blur = blur
        self.vhs = vhs
        self.effects = effects
    }

    /// ロケールに合わせた表示名（日本語以外は英語表記）。
    func displayName(for locale: Locale) -> String {
        if locale.language.languageCode?.identifier == "ja" {
            return displayNameJa
        }
        return displayNameEn
    }
}
