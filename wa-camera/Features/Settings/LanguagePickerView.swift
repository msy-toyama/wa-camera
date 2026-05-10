//
//  LanguagePickerView.swift
//  和カメラ - 言語選択 (v1.1)
//

import SwiftUI

struct LanguagePickerView: View {
    @State private var service = LanguageService.shared
    /// 選択時に呼ばれる（再起動推奨アラート表示などで使用）
    var onChange: ((AppLanguage) -> Void)? = nil

    var body: some View {
        List {
            ForEach(AppLanguage.allCases) { lang in
                Button {
                    WaHaptics.selection()
                    service.set(lang)
                    onChange?(lang)
                } label: {
                    HStack {
                        Text(lang.flag).font(.system(size: 20))
                        Text(lang.nativeName)
                            .foregroundStyle(.primary)
                        Spacer()
                        if service.current == lang {
                            Image(systemName: "checkmark")
                                .foregroundStyle(WaColor.shu)
                        }
                    }
                }
            }
        }
        .navigationTitle("言語")
        .navigationBarTitleDisplayMode(.inline)
    }
}
