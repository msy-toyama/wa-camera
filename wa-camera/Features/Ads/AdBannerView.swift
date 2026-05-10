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
    /// AdMob のバナー広告ユニット ID（v1.1）
    static let unitID = "ca-app-pub-9435085772156296/9833303778"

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

    func makeUIView(context: Context) -> BannerView {
        AdsBootstrap.startMobileAdsIfAvailable()
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = unitID
        banner.rootViewController = UIApplication.shared
            .connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
            .first
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {}
}
#endif
