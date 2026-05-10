//
//  BundleEx.swift
//  和カメラ - Bundle.main の localizedString を選択言語にスウィズルする
//
//  目的: AppleLanguages の上書きだけだと NSLocalizedString / String(localized:)
//        は次回起動まで古いままになる場合がある。動的差し替えで即時反映する。
//

import Foundation
import ObjectiveC

final class BundleEx: Bundle, @unchecked Sendable {

    /// 選択された言語コード（"ja"/"en" など）。nil の場合は標準動作。
    nonisolated(unsafe) static var overrideLanguage: String?

    private static var didSwizzle = false

    /// クラスを Bundle.main に対してスウィズル（最初の呼び出しで一度だけ）。
    nonisolated static func installSwizzleIfNeeded() {
        guard !didSwizzle else { return }
        didSwizzle = true
        object_setClass(Bundle.main, BundleEx.self)
    }

    override func localizedString(forKey key: String,
                                   value: String?,
                                   table tableName: String?) -> String {
        if let lang = BundleEx.overrideLanguage,
           let path = Bundle.main.path(forResource: lang, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle.localizedString(forKey: key, value: value, table: tableName)
        }
        return super.localizedString(forKey: key, value: value, table: tableName)
    }
}
