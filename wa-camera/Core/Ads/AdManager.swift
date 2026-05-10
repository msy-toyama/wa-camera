//
//  AdManager.swift
//  和カメラ - 広告マネージャ (Phase 5 stub)
//
//  実 SDK の組み込みは v1.0 リリース前の最終工程で行う。
//  ここではプロトコル + No-op 実装のみを提供し、UI と既に切り替え点を作っておく。
//

import Foundation

protocol AdManaging: AnyObject, Sendable {
    func preloadInterstitial()
    func showInterstitialIfNeeded() async
    var canShowAds: Bool { get }
}

final class StubAdManager: AdManaging, @unchecked Sendable {
    var canShowAds: Bool { false }
    func preloadInterstitial() {}
    func showInterstitialIfNeeded() async {}
}

@MainActor
enum Ads {
    /// アプリ全体で参照する広告マネージャ（Pro 中は呼ばれない想定）
    static let shared: any AdManaging = StubAdManager()
}
