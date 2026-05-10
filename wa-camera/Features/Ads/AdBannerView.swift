//
//  AdBannerView.swift
//  和カメラ - AdMob バナー (v1.1, 無料プランのみ表示)
//
//  Google Mobile Ads SDK は SwiftPM で
//    https://github.com/googleads/swift-package-manager-google-mobile-ads
//  を追加する必要がある。SDK 未追加でもビルドが通るよう
//  canImport で分岐している。
//

import SwiftUI
import UIKit

#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

/// 無料プランのときだけ AdMob バナーを描画するビュー。
/// Pro 課金中は EmptyView を返して何も表示しない。
struct AdBannerView: View {
    /// 本番バナー広告ユニット ID（AdMob で発行）。
    static let productionUnitID = "ca-app-pub-9435085772156296/9833303778"

    /// Google 公式のテスト用バナー広告ユニット ID。
    /// Debug ビルドではこちらを使い、確実にテスト広告を出す。
    /// （本番 ID は AdMob でアプリを公開状態にするまで fill rate が 0% になるため）
    static let testUnitID = "ca-app-pub-3940256099942544/2934735716"

    /// 現在のビルドで使用するバナー ID。
    static var unitID: String {
        #if DEBUG
        return testUnitID
        #else
        return productionUnitID
        #endif
    }

    var body: some View {
        if SubscriptionState.shared.isPro {
            EmptyView()
        } else {
            #if canImport(GoogleMobileAds)
            BannerRepresentable(unitID: AdBannerView.unitID)
                .frame(height: 50)
                .task {
                    await AdsBootstrap.requestTrackingAuthorizationIfNeeded()
                }
            #else
            // SDK 未統合時のプレースホルダ（リリース前に必ず SwiftPM で追加すること）
            Color.clear.frame(height: 0)
            #endif
        }
    }
}

#if canImport(GoogleMobileAds)
private struct BannerRepresentable: UIViewRepresentable {
    let unitID: String

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> BannerView {
        AdsBootstrap.startMobileAdsIfAvailable()
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = unitID
        banner.rootViewController = UIApplication.shared
            .connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
            .first
        banner.delegate = context.coordinator
        banner.load(Request())
        #if DEBUG
        print("[AdBanner] requesting unitID=\(unitID)")
        #endif
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {}

    final class Coordinator: NSObject, BannerViewDelegate {
        func bannerViewDidReceiveAd(_ bannerView: BannerView) {
            #if DEBUG
            print("[AdBanner] ✓ did receive ad (unitID=\(bannerView.adUnitID ?? "nil"))")
            #endif
        }
        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) {
            #if DEBUG
            print("[AdBanner] ✗ failed: \(error.localizedDescription)")
            #endif
        }
    }
}
#endif
