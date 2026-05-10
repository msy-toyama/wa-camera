//
//  AppSettings.swift
//  和カメラ - ユーザー設定 (v1.2)
//
//  UserDefaults を裏側に持つ軽量な観測対象設定ストア。
//

import Foundation
import SwiftUI

@MainActor
@Observable
final class AppSettings {
    static let shared = AppSettings()

    private enum Key {
        static let autoSaveToPhotos = "wa_camera_auto_save_to_photos"
        static let savedCount = "wa_camera_saved_count"
        static let lastReviewRequestVersion = "wa_camera_last_review_request_version"
    }

    /// 写真を保存した際に、iPhone の「写真」アプリにも自動的にコピーするか。
    /// 既定 ON（v1.4）。
    var autoSaveToPhotos: Bool {
        didSet {
            UserDefaults.standard.set(autoSaveToPhotos, forKey: Key.autoSaveToPhotos)
        }
    }

    /// アプリ内に保存された写真／動画の累計件数（編集保存・録画保存ともに +1）。
    /// レビュー要求の発火タイミング判定に使用。
    var savedCount: Int {
        didSet {
            UserDefaults.standard.set(savedCount, forKey: Key.savedCount)
        }
    }

    /// 直近で SKStoreReviewController.requestReview を呼んだアプリバージョン。
    /// 同一バージョンでの多重要求を抑制するために保持。
    var lastReviewRequestVersion: String? {
        didSet {
            UserDefaults.standard.set(lastReviewRequestVersion, forKey: Key.lastReviewRequestVersion)
        }
    }

    private init() {
        // v1.4: autoSaveToPhotos は初回起動時のデフォルトを true とする。
        // すでにユーザーが設定を触っていれば（UserDefaults にキーがあるなら）それを尊重。
        if UserDefaults.standard.object(forKey: Key.autoSaveToPhotos) == nil {
            self.autoSaveToPhotos = true
            UserDefaults.standard.set(true, forKey: Key.autoSaveToPhotos)
        } else {
            self.autoSaveToPhotos = UserDefaults.standard.bool(forKey: Key.autoSaveToPhotos)
        }
        self.savedCount = UserDefaults.standard.integer(forKey: Key.savedCount)
        self.lastReviewRequestVersion = UserDefaults.standard.string(forKey: Key.lastReviewRequestVersion)
    }
}
