//
//  SettingsView.swift
//  和カメラ - 設定画面 (Phase 6)
//

import SwiftUI
import UIKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var subscription = SubscriptionState.shared
    @State private var purchase = PurchaseManager()
    @State private var showsPaywall = false
    @State private var languageService = LanguageService.shared
    @State private var settings = AppSettings.shared

    private let appVersion: String = {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(v) (\(b))"
    }()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if subscription.isPro {
                        HStack {
                            Image(systemName: "crown.fill").foregroundStyle(WaColor.kincha)
                            Text("和カメラ Pro 利用中")
                                .font(WaTypography.bodyBold(14))
                        }
                    } else {
                        Button {
                            showsPaywall = true
                        } label: {
                            HStack {
                                Image(systemName: "crown.fill").foregroundStyle(WaColor.kincha)
                                Text("Pro にアップグレード")
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(.secondary)
                            }
                        }
                        Button("購入を復元") {
                            Task { await purchase.restore() }
                        }
                    }
                } header: { Text("Pro") }

                Section {
                    Toggle(isOn: $settings.autoSaveToPhotos) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("写真アプリにも保存")
                            Text("オンにすると、保存時にアプリ内と iPhone の「写真」アプリの両方に保存されます。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: { Text("保存") }

                Section {
                    Button("App をレビューする") { rateApp() }
                } header: { Text("情報") }

                Section {
                    NavigationLink {
                        LanguagePickerView { _ in }
                    } label: {
                        HStack {
                            Text("言語")
                            Spacer()
                            Text("\(languageService.current.flag) \(languageService.current.nativeName)")
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: { Text("言語") }

                Section {
                    HStack {
                        Text("バージョン")
                        Spacer()
                        Text(appVersion).foregroundStyle(.secondary)
                    }
                } header: { Text("和カメラについて") }

                #if DEBUG
                Section {
                    Toggle(isOn: Binding(
                        get: { subscription.debugForceFree },
                        set: { subscription.debugForceFree = $0 }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: "Free 版として動作")
                            Text(verbatim: "Debug ビルド専用。ON で Pro 機能をロック表示にしてテスト可能。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: { Text(verbatim: "Debug") }
                #endif

                if !subscription.isPro {
                    Section {
                        AdBannerView()
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    }
                }
            }
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $showsPaywall) {
            PaywallView()
        }
    }

    private func rateApp() {
        // App Store Connect 反映後に正規 ID へ。今は設定アプリ等を開く。
        if let url = URL(string: "https://apps.apple.com/app/id000000000?action=write-review") {
            UIApplication.shared.open(url)
        }
    }
}
