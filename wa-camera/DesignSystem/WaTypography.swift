//
//  WaTypography.swift
//  和カメラ - タイポグラフィ
//

import SwiftUI

enum WaTypography {
    /// タイトル用：明朝体ベース
    static func title(_ size: CGFloat = 28) -> Font {
        if let _ = UIFont(name: "HiraMinProN-W6", size: size) {
            return Font.custom("HiraMinProN-W6", size: size)
        }
        return Font.system(size: size, weight: .semibold, design: .serif)
    }

    /// 本文用：ヒラギノ角ゴ
    static func body(_ size: CGFloat = 15) -> Font {
        if let _ = UIFont(name: "HiraginoSans-W3", size: size) {
            return Font.custom("HiraginoSans-W3", size: size)
        }
        return Font.system(size: size, weight: .regular)
    }

    /// 強調本文
    static func bodyBold(_ size: CGFloat = 15) -> Font {
        if let _ = UIFont(name: "HiraginoSans-W6", size: size) {
            return Font.custom("HiraginoSans-W6", size: size)
        }
        return Font.system(size: size, weight: .semibold)
    }

    /// キャプション
    static func caption(_ size: CGFloat = 11) -> Font {
        if let _ = UIFont(name: "HiraginoSans-W3", size: size) {
            return Font.custom("HiraginoSans-W3", size: size)
        }
        return Font.system(size: size, weight: .regular)
    }

    /// プリセット名・モノスペース風
    static func mono(_ size: CGFloat = 12) -> Font {
        Font.system(size: size, weight: .medium, design: .monospaced)
    }
}
