//
//  CameraTitleView.swift
//  和カメラ - カメラ画面の上部タイトル（多言語対応）
//
//  - 日本語: 「和カメラ」（20pt + tracking 8）
//  - その他: "Japan Vintage Camera" (14pt + tracking 2、長さ自動縮小)
//

import SwiftUI

struct CameraTitleView: View {
    @Environment(\.locale) private var locale

    private var isJapanese: Bool {
        locale.language.languageCode?.identifier == "ja"
    }

    var body: some View {
        Group {
            if isJapanese {
                Text("camera.title.ja")
                    .font(WaTypography.title(20))
                    .tracking(8)
            } else {
                // 国際ブランドマーク（短く統一して切り詰め "..." を防ぐ）
                Text("camera.title.intl")
                    .font(WaTypography.title(15))
                    .tracking(3)
            }
        }
        .foregroundStyle(WaColor.washi)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .truncationMode(.tail)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: 240)
        .accessibilityAddTraits(.isHeader)
    }
}
