//
//  LanguageService.swift
//  和カメラ - アプリ内言語切替 (v1.1)
//

import Foundation
import SwiftUI

/// アプリでサポートする言語。enum の rawValue は BCP-47 / Apple ロケール ID。
enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system  = "system"
    case ja      = "ja"
    case en      = "en"
    case zhHans  = "zh-Hans"
    case zhHant  = "zh-Hant"
    case ko      = "ko"
    case es      = "es"
    case fr      = "fr"
    case de      = "de"
    case ptBR    = "pt-BR"
    case ru      = "ru"
    case ar      = "ar"
    case hi      = "hi"
    case id      = "id"
    case it      = "it"
    case vi      = "vi"
    case th      = "th"

    var id: String { rawValue }

    /// 言語そのものでの表示名（ネイティブ表記）
    var nativeName: String {
        switch self {
        case .system: return String(localized: "system_language")
        case .ja:     return "日本語"
        case .en:     return "English"
        case .zhHans: return "简体中文"
        case .zhHant: return "繁體中文"
        case .ko:     return "한국어"
        case .es:     return "Español"
        case .fr:     return "Français"
        case .de:     return "Deutsch"
        case .ptBR:   return "Português (Brasil)"
        case .ru:     return "Русский"
        case .ar:     return "العربية"
        case .hi:     return "हिन्दी"
        case .id:     return "Bahasa Indonesia"
        case .it:     return "Italiano"
        case .vi:     return "Tiếng Việt"
        case .th:     return "ไทย"
        }
    }

    /// 設定画面やオンボーディングで使う短い言語コード。
    var shortCode: String {
        switch self {
        case .system: return "AUTO"
        case .ja: return "JA"
        case .en: return "EN"
        case .zhHans: return "ZH-S"
        case .zhHant: return "ZH-T"
        case .ko: return "KO"
        case .es: return "ES"
        case .fr: return "FR"
        case .de: return "DE"
        case .ptBR: return "PT"
        case .ru: return "RU"
        case .ar: return "AR"
        case .hi: return "HI"
        case .id: return "ID"
        case .it: return "IT"
        case .vi: return "VI"
        case .th: return "TH"
        }
    }

    /// 設定画面などの小さな補助表示用。各言語の国旗 emoji（system は地球儀）。
    var flag: String {
        switch self {
        case .system: return "🌐"
        case .ja:     return "🇯🇵"
        case .en:     return "🇺🇸"
        case .zhHans: return "🇨🇳"
        case .zhHant: return "🇹🇼"
        case .ko:     return "🇰🇷"
        case .es:     return "🇪🇸"
        case .fr:     return "🇫🇷"
        case .de:     return "🇩🇪"
        case .ptBR:   return "🇧🇷"
        case .ru:     return "🇷🇺"
        case .ar:     return "🇸🇦"
        case .hi:     return "🇮🇳"
        case .id:     return "🇮🇩"
        case .it:     return "🇮🇹"
        case .vi:     return "🇻🇳"
        case .th:     return "🇹🇭"
        }
    }

    var isRTL: Bool { self == .ar }
}

/// 起動時に AppleLanguages を上書きすることでアプリの言語を切り替える。
/// （iOS 18+ の `Bundle.applicationLocalization` は読み取り専用。実用は AppleLanguages 上書き＋再起動推奨。）
@MainActor
@Observable
final class LanguageService {
    static let shared = LanguageService()

    private let storageKey = "appLanguage"
    private(set) var current: AppLanguage

    private init() {
        let raw = UserDefaults.standard.string(forKey: "appLanguage") ?? AppLanguage.system.rawValue
        self.current = AppLanguage(rawValue: raw) ?? .system
        applyToBundle()
    }

    /// ユーザーが言語を選択した時に呼ぶ。再起動するまで変化は限定的（Locale.preferredLanguages は反映済み）。
    func set(_ language: AppLanguage) {
        current = language
        UserDefaults.standard.set(language.rawValue, forKey: storageKey)
        applyToBundle()
    }

    /// AppleLanguages を書き換えて Locale.preferredLanguages 経由で SwiftUI Text(LocalizedStringKey) に反映する。
    private func applyToBundle() {
        switch current {
        case .system:
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
        default:
            UserDefaults.standard.set([current.rawValue], forKey: "AppleLanguages")
        }
        UserDefaults.standard.synchronize()
        // Bundle.main を選択言語の .lproj に差し替えて String(localized:) も即時反映させる。
        // BundleEx.installSwizzleIfNeeded()
        // BundleEx.overrideLanguage = (current == .system) ? nil : current.rawValue
    }

    /// SwiftUI ビューに渡す Locale。.system の場合はシステム既定を返す。
    var effectiveLocale: Locale {
        switch current {
        case .system: return Locale.current
        default: return Locale(identifier: current.rawValue)
        }
    }

    var layoutDirection: LayoutDirection {
        current.isRTL ? .rightToLeft : .leftToRight
    }
}
