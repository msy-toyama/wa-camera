//
//  WaColor.swift
//  和カメラ - 日本の伝統色をベースにしたカラーパレット
//

import SwiftUI

enum WaColor {
    /// 墨 (sumi) - ほぼ黒だが完全な黒ではない深い墨色
    static let sumi = Color(red: 0.10, green: 0.10, blue: 0.11)

    /// 漆黒 - UIの背景に使うやや深い黒
    static let shikkoku = Color(red: 0.06, green: 0.06, blue: 0.07)

    /// 和紙 (washi) - クリーム系の柔らかい白
    static let washi = Color(red: 0.96, green: 0.94, blue: 0.90)

    /// 生成 (kinari) - 和紙よりわずかに暖色寄り
    static let kinari = Color(red: 0.93, green: 0.89, blue: 0.82)

    /// 朱 (shu) - アプリのアクセントカラー、シャッターやCTAに使用
    static let shu = Color(red: 0.78, green: 0.21, blue: 0.18)

    /// 朱（薄め） - ホバー/プレス状態用
    static let shuLight = Color(red: 0.86, green: 0.32, blue: 0.27)

    /// 藍 (ai) - 落ち着いた濃紺
    static let ai = Color(red: 0.12, green: 0.23, blue: 0.37)

    /// 抹茶 (matcha) - 渋い緑
    static let matcha = Color(red: 0.48, green: 0.56, blue: 0.36)

    /// 金茶 (kincha) - 深い金色、Pro バッジに使用
    static let kincha = Color(red: 0.72, green: 0.53, blue: 0.04)

    /// 鼠色 (nezumi) - グレー、セカンダリテキスト
    static let nezumi = Color(red: 0.55, green: 0.53, blue: 0.50)

    /// 半透明オーバーレイ
    static let overlay = Color.black.opacity(0.55)
}
