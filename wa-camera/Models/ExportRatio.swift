//
//  ExportRatio.swift
//  和カメラ - 書き出し比率 (Phase 3)
//

import CoreGraphics
import Foundation
import SwiftUI

enum ExportRatio: String, CaseIterable, Codable, Sendable, Identifiable {
    case original  // 元の比率
    case square    // 1:1
    case ratio4_5  // 4:5 (Instagram)
    case ratio3_4  // 3:4
    case ratio16_9 // 16:9

    var id: String { rawValue }

    var displayNameJa: String {
        switch self {
        case .original: return "そのまま"
        case .square: return "1:1"
        case .ratio4_5: return "4:5"
        case .ratio3_4: return "3:4"
        case .ratio16_9: return "16:9"
        }
    }

    var displayNameKey: String { displayNameJa }

    var displayNameKeyAsLocalized: LocalizedStringKey { LocalizedStringKey(displayNameJa) }

    /// width / height (original は nil)
    nonisolated var aspectRatio: CGFloat? {
        switch self {
        case .original: return nil
        case .square: return 1.0
        case .ratio4_5: return 4.0 / 5.0
        case .ratio3_4: return 3.0 / 4.0
        case .ratio16_9: return 16.0 / 9.0
        }
    }
}
