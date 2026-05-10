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
            // Debug: シミュレータと開発端末をテストデバイスとして登録（本番 ID でも安全に動かせる）
            #if DEBUG
            MobileAds.shared.requestConfiguration.testDeviceIdentifiers = [
                "Simulator"
            ]
            #endif
            MobileAds.shared.start { status in
                #if DEBUG
                let names = status.adapterStatusesByClassName.keys.joined(separator: ", ")
                print("[AdMob] start completed. adapters=[\(names)]")
                #endif
            }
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
