//
//  AdsBootstrap.swift
//  和カメラ - AdMob / ATT 初期化
//

import Foundation

#if canImport(AppTrackingTransparency)
import AppTrackingTransparency
#endif

#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

@MainActor
enum AdsBootstrap {
    private static var didStartMobileAds = false
    private static var didRequestTrackingAuthorization = false

    static func startMobileAdsIfAvailable() {
        #if canImport(GoogleMobileAds)
        guard !didStartMobileAds else { return }
        didStartMobileAds = true
        DispatchQueue.main.async {
            MobileAds.shared.start(completionHandler: nil)
        }
        #endif
    }

    static func requestTrackingAuthorizationIfNeeded() async {
        #if canImport(AppTrackingTransparency)
        guard !didRequestTrackingAuthorization else { return }
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        didRequestTrackingAuthorization = true
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            ATTrackingManager.requestTrackingAuthorization { _ in
                continuation.resume()
            }
        }
        #endif
    }
}
