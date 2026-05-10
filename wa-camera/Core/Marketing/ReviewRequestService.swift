//
//  ReviewRequestService.swift
//  和カメラ - App Store レビュー要求 (v1.3)
//
//  写真／動画の保存件数を契機に SKStoreReviewController.requestReview を呼ぶ。
//  Apple のガイドライン:
//   - 1 ユーザーあたり 365 日で最大 3 回までしか OS が表示しない（システム制御）。
//   - 同一バージョンで重複呼び出しを避ける（lastReviewRequestVersion で抑制）。
//   - 否定的な誘導は禁止。本実装は保存成功（ポジティブな瞬間）でのみ呼ぶ。
//

import Foundation
import StoreKit
import UIKit

@MainActor
enum ReviewRequestService {

    /// 累計保存件数を 1 増やして、必要なら OS のレビュー要求を表示する。
    /// 呼び出し場所: 写真編集の保存成功直後、動画保存成功直後 など。
    static func registerSaveAndRequestIfNeeded() {
        let settings = AppSettings.shared
        settings.savedCount += 1
        let count = settings.savedCount

        // トリガー: 初回 (1 枚目)、10 枚目、30 枚目、100 枚目。
        // OS 側で年 3 回制限があるので、控えめに節目だけ呼ぶ。
        let triggers: Set<Int> = [1, 10, 30, 100]
        guard triggers.contains(count) else { return }

        // 同一バージョンで一度呼んでいたらスキップ。
        let currentVersion = Bundle.main
            .object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        if settings.lastReviewRequestVersion == currentVersion { return }

        // ユーザーに「保存できた！」という体験を一瞬味わわせてから提示。
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            await MainActor.run {
                presentReviewRequest()
                settings.lastReviewRequestVersion = currentVersion
            }
        }
    }

    /// 設定画面などから手動でレビューページを開きたい場合のヘルパ。
    /// （SKStoreReviewController は呼べる時しか出ないため、こちらは確実に開く）
    static func openWriteReviewPage(appStoreID: String) {
        // 配信開始前は appStoreID = "0000000000" で開かない動作に。
        guard let url = URL(
            string: "https://apps.apple.com/app/id\(appStoreID)?action=write-review"
        ) else { return }
        UIApplication.shared.open(url)
    }

    // MARK: - Private

    private static func presentReviewRequest() {
        guard let scene = activeWindowScene() else { return }
        AppStore.requestReview(in: scene)
    }

    private static func activeWindowScene() -> UIWindowScene? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
            ?? UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first
    }
}
