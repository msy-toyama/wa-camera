//
//  PresetPickerView.swift
//  和カメラ - 視覚的プリセットピッカー (v1.1)
//
//  v1.1 変更点: 文字チップから画像チップへ。
//  PresetThumbnailService が生成した「リファレンス画像 × プリセット」の
//  サムネイルを表示し、ユーザーは視覚的にプリセットを選べる。
//

import SwiftUI

struct PresetPickerView: View {
    let presets: [CameraPreset]
    @Binding var selectedID: String
    var isPro: Bool = false
    @Environment(\.locale) private var locale
    var onSelect: (CameraPreset) -> Void

    @State private var thumbs = PresetThumbnailService.shared

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: WaSpacing.s) {
                    ForEach(presets) { preset in
                        chip(for: preset)
                            .id(preset.id)
                            .onTapGesture {
                                WaHaptics.selection()
                                selectedID = preset.id
                                onSelect(preset)
                            }
                    }
                }
                .padding(.horizontal, WaSpacing.l)
            }
            .onChange(of: selectedID) { _, newValue in
                withAnimation(.easeOut(duration: 0.25)) {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
        }
    }

    private func chip(for preset: CameraPreset) -> some View {
        let selected = preset.id == selectedID
        let locked = preset.isPro && !isPro
        return VStack(spacing: 4) {
            ZStack {
                if let img = thumbs.presetThumbnails[preset.id] {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                } else {
                    LinearGradient(colors: [WaColor.shu.opacity(0.6), WaColor.kincha.opacity(0.4)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                }
                if locked {
                    Color.black.opacity(0.45)
                    Image(systemName: "lock.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(WaColor.kincha)
                }
            }
            .frame(width: 44, height: 44)
            .clipShape(RoundedRectangle(cornerRadius: WaCorner.s, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: WaCorner.s, style: .continuous)
                    .stroke(selected ? WaColor.shu : WaColor.washi.opacity(0.18),
                            lineWidth: selected ? 2 : 0.5)
            )
            Text(preset.displayName(for: locale))
                .font(WaTypography.caption(9))
                .foregroundStyle(selected ? WaColor.washi : WaColor.kinari.opacity(0.7))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: 76)
        }
        .opacity(locked ? 0.7 : 1.0)
    }
}
