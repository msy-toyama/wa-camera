//
//  wa_cameraApp.swift
//  和カメラ / Japan Vintage Camera
//
//  v1.1: ユーザー選択言語を環境に流し込む。
//

import SwiftData
import SwiftUI

@main
struct wa_cameraApp: App {
    let modelContainer: ModelContainer
    @State private var languageService = LanguageService.shared

    init() {
        // SwiftData / Core Data が `Library/Application Support` を必要とするが、
        // iOS 17+ ではこのディレクトリが初回起動時に存在せず、フレームワーク内部で
        // ノイズの多いリカバリログ（"Failed to stat path…"）が出る。
        // 事前に明示的に作成しておくことでログを抑制する。
        if let appSupport = try? FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        ) {
            _ = appSupport
        }

        do {
            modelContainer = try ModelContainer(for: AppPhoto.self)
        } catch {
            print("Failed to create ModelContainer: \(error)")
            // 既存のデータベースとスキーマが不一致の場合などを考慮し、メモリ内でフォールバックする
            do {
                let config = ModelConfiguration(isStoredInMemoryOnly: true)
                modelContainer = try ModelContainer(for: AppPhoto.self, configurations: config)
            } catch {
                fatalError("Failed to fallback ModelContainer: \(error)")
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            CameraView()
                .environment(\.locale, languageService.effectiveLocale)
                .environment(\.layoutDirection, languageService.layoutDirection)
        }
        .modelContainer(modelContainer)
    }
}
