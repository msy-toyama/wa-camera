//
//  SubscriptionState.swift
//  和カメラ - Pro 状態のグローバルストア (Phase 5 で本実装)
//

import Foundation

@MainActor
@Observable
final class SubscriptionState {
    private static let cacheKey = "wa_camera_is_pro_cached"
    #if DEBUG
    private static let debugForceFreeKey = "wa_camera_debug_force_free"

    /// Debug ビルド専用：true のときは Pro 状態に関わらず Free 版として振る舞う。
    /// Release ビルドではこのプロパティ自体が存在しない（#if DEBUG）。
    var debugForceFree: Bool {
        didSet {
            UserDefaults.standard.set(debugForceFree, forKey: Self.debugForceFreeKey)
            // ストアド `isPro` を再計算して Observable 通知を確実に発火させる。
            recomputeIsPro()
        }
    }
    #endif

    /// 実エンタイトルメントに基づく内部の Pro 状態。
    /// PurchaseManager から `setEntitlement(_:)` 経由で更新される。
    private var entitlementIsPro: Bool {
        didSet {
            UserDefaults.standard.set(entitlementIsPro, forKey: Self.cacheKey)
            recomputeIsPro()
        }
    }

    /// アプリ全体から参照される Pro 状態（ストアド）。
    /// `debugForceFree` または `entitlementIsPro` の変化で `recomputeIsPro()` が更新する。
    /// ストアドにすることで `@Observable` の更新通知を確実に発火させる。
    private(set) var isPro: Bool

    /// StoreKit のエンタイトルメント結果を受け付ける唯一のエントリポイント。
    func setEntitlement(_ value: Bool) {
        entitlementIsPro = value
    }

    private func recomputeIsPro() {
        #if DEBUG
        let next = debugForceFree ? false : entitlementIsPro
        #else
        let next = entitlementIsPro
        #endif
        if isPro != next { isPro = next }
    }

    private init() {
        #if DEBUG
        let forceFree = UserDefaults.standard.bool(forKey: Self.debugForceFreeKey)
        self.debugForceFree = forceFree
        // 実機 Debug ビルドでは Pro 機能テストのため初期値を Pro とする。
        self.entitlementIsPro = true
        UserDefaults.standard.set(true, forKey: Self.cacheKey)
        self.isPro = forceFree ? false : true
        #else
        let cached = UserDefaults.standard.bool(forKey: Self.cacheKey)
        self.entitlementIsPro = cached
        self.isPro = cached
        #endif
    }

    /// シングルトン（アプリ全体で 1 つ）
    static let shared = SubscriptionState()
}
