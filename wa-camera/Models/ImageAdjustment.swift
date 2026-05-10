//
//  ImageAdjustment.swift
//  和カメラ - 画像調整パラメータ (設計書 §8.3)
//

import Foundation

/// 写真の基本的なトーン調整値。すべてのスライダー入力はここに収束する。
/// 範囲は設計書に従い -1.0...1.0 を基本とする。
struct ImageAdjustment: Codable, Equatable, Sendable {
    var exposure: Double = 0      // -1.0 ... 1.0  → CIExposureAdjust ev (×2 で換算)
    var brightness: Double = 0    // -1.0 ... 1.0
    var contrast: Double = 0      // -1.0 ... 1.0  → CIColorControls contrast (1 + value*0.5)
    var highlights: Double = 0    // -1.0 ... 1.0  → highlightAmount: 1 - max(0,value)*0.7
    var shadows: Double = 0       // -1.0 ... 1.0  → shadowAmount: max(0,value)*0.7
    var saturation: Double = 0    // -1.0 ... 1.0  → 1 + value
    var vibrance: Double = 0      // -1.0 ... 1.0
    var warmth: Double = 0        // -1.0 ... 1.0  → 6500 + value*1500
    var tint: Double = 0          // -1.0 ... 1.0
    var texture: Double = 0       // -1.0 ... 1.0  正値=シャープ、負値=ふんわり化（v1.4）
    var clarity: Double = 0       // -1.0 ... 1.0  正値=シャープ、負値=ふんわり化（v1.4）
    var fade: Double = 0          //  0.0 ... 1.0
    var vignette: Double = 0      // -1.0 ... 1.0  正値=四隅暗、負値=中心暗の逆ビネット（v1.4）

    nonisolated static let identity = ImageAdjustment()
}

struct GrainSetting: Codable, Equatable, Sendable {
    var amount: Double = 0     // 0...1
    var size: Double = 0.5     // 0...1
    var roughness: Double = 0.5
    var monochrome: Bool = false
    var seed: UInt32 = 0xC0FFEE

    nonisolated static let none = GrainSetting()
}

struct BlurSetting: Codable, Equatable, Sendable {
    var amount: Double = 0     // 0...1
    var glow: Double = 0       // 0...1（ソフトフォーカス強度）

    nonisolated static let none = BlurSetting()
}

struct VHSSetting: Codable, Equatable, Sendable {
    var noiseAmount: Double = 0
    var colorShift: Double = 0
    var scanlineAmount: Double = 0
    var blurAmount: Double = 0
    var chromaticAberration: Double = 0
    var dateOverlayEnabled: Bool = false

    nonisolated static let none = VHSSetting()
}
