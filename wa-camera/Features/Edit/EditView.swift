//
//  EditView.swift
//  和カメラ - 編集画面 (Phase 3)
//

import SwiftData
import SwiftUI

struct EditView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: EditViewModel
    @State private var permissions = PermissionManager()
    @State private var saveStatus: SaveStatus = .idle
    @State private var activeTab: EditTab = .preset
    @State private var showsSaveDialog = false
    @State private var showsPaywall = false
    @State private var subscription = SubscriptionState.shared
    /// v1.6 (R1-04): カスタム背景色トグルを OFF→ON した際に前回選択色を復元するための保持。
    @State private var lastFrameBgHex: UInt32 = 0xF5F0E6

    /// v1.4: Pro 限定タブ。質感・粒子・ぼかし・額は買い切り Pro でのみ使える。
    private static let proOnlyTabs: Set<EditTab> = [.texture, .grain, .blur, .frame]

    private func isProRequired(_ tab: EditTab) -> Bool {
        Self.proOnlyTabs.contains(tab)
    }

    private func isLocked(_ tab: EditTab) -> Bool {
        isProRequired(tab) && !subscription.isPro
    }

    /// 再編集対象（あれば「上書き保存」を選択肢として出す）
    let existingPhoto: AppPhoto?
    let onClose: () -> Void

    init(image: UIImage,
         presetID: String = PresetCatalog.defaultPreset.id,
         existingPhoto: AppPhoto? = nil,
         onClose: @escaping () -> Void) {
        if let existing = existingPhoto {
            _viewModel = State(initialValue: EditViewModel(existing: existing, original: image))
        } else {
            _viewModel = State(initialValue: EditViewModel(original: image, presetID: presetID))
        }
        self.existingPhoto = existingPhoto
        self.onClose = onClose
    }

    enum SaveStatus: Equatable {
        case idle, saving, saved, error(String)
    }

    enum EditTab: String, CaseIterable, Identifiable {
        case preset, light, color, texture, grain, blur, date, frame, ratio
        var id: String { rawValue }
        /// v1.5: Text() に渡したときにローカライズされるよう LocalizedStringKey を返す。
        /// String を渡すと SwiftUI は verbatim 描画としてローカライズをスキップするため、
        /// LocalizedStringKey で返すことが重要。
        var localizedKey: LocalizedStringKey {
            switch self {
            case .preset: return "プリセット"
            case .light: return "光"
            case .color: return "色"
            case .texture: return "質感"
            case .grain: return "粒子"
            case .blur: return "ぼかし"
            case .date: return "日付"
            case .frame: return "額"
            case .ratio: return "比率"
            }
        }
        var symbol: String {
            switch self {
            case .preset: return "wand.and.stars"
            case .light: return "sun.max"
            case .color: return "paintpalette"
            case .texture: return "circle.hexagongrid"
            case .grain: return "circle.grid.3x3.fill"
            case .blur: return "drop.fill"
            case .date: return "calendar"
            case .frame: return "photo.artframe"
            case .ratio: return "aspectratio"
            }
        }
    }

    var body: some View {
        ZStack {
            WaColor.shikkoku.ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                previewArea
                tabBar
                panel
                    .frame(maxWidth: .infinity)
                    .frame(height: 200)
                    .padding(.bottom, WaSpacing.l)
            }
        }
        .safeAreaInset(edge: .bottom) {
            AdBannerView()
        }
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .sheet(isPresented: $showsPaywall) {
            PaywallView()
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack {
            Button {
                onClose()
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(WaColor.washi)
                    .frame(width: 40, height: 40)
            }
            Spacer()
            Text("編集")
                .font(WaTypography.title(18))
                .tracking(6)
                .foregroundStyle(WaColor.washi)
            Spacer()
            Button {
                if existingPhoto != nil {
                    showsSaveDialog = true
                } else {
                    Task { await save(asNew: true) }
                }
            } label: {
                Group {
                    switch saveStatus {
                    case .saving:
                        ProgressView().tint(WaColor.washi)
                    case .saved:
                        Image(systemName: "checkmark")
                    default:
                        Text("保存")
                            .font(WaTypography.bodyBold(14))
                    }
                }
                .frame(width: 60, height: 36)
                .background(
                    RoundedRectangle(cornerRadius: WaCorner.s, style: .continuous)
                        .fill(WaColor.shu)
                )
                .foregroundStyle(WaColor.washi)
            }
            .disabled(saveStatus == .saving)
            .confirmationDialog("保存方法", isPresented: $showsSaveDialog) {
                Button("上書き保存") { Task { await save(asNew: false) } }
                Button("別名で保存") { Task { await save(asNew: true) } }
                Button("キャンセル", role: .cancel) {}
            }
        }
        .padding(.horizontal, WaSpacing.m)
        .padding(.vertical, WaSpacing.xs)
    }

    // MARK: - Preview

    private var previewArea: some View {
        ZStack {
            Image(uiImage: viewModel.previewImage)
                .resizable()
                .scaledToFit()
                .padding(WaSpacing.m)
            if viewModel.isRendering {
                ProgressView()
                    .tint(WaColor.washi.opacity(0.7))
                    .padding(8)
                    .background(.black.opacity(0.4), in: Circle())
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Tab bar

    private var tabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: WaSpacing.m) {
                ForEach(EditTab.allCases) { tab in
                    Button {
                        WaHaptics.selection()
                        if isLocked(tab) {
                            showsPaywall = true
                        } else {
                            activeTab = tab
                        }
                    } label: {
                        VStack(spacing: 2) {
                            ZStack(alignment: .topTrailing) {
                                Image(systemName: tab.symbol)
                                    .font(.system(size: 16))
                                if isLocked(tab) {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 8, weight: .bold))
                                        .foregroundStyle(WaColor.kincha)
                                        .offset(x: 8, y: -6)
                                }
                            }
                            Text(tab.localizedKey)
                                .font(WaTypography.caption(10))
                        }
                        .foregroundStyle(activeTab == tab ? WaColor.shu : WaColor.washi.opacity(0.6))
                        .frame(width: 56, height: 48)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, WaSpacing.m)
        }
        .frame(height: 56)
        .background(
            Rectangle().fill(.black.opacity(0.5))
                .overlay(Rectangle().frame(height: 0.5).foregroundStyle(WaColor.washi.opacity(0.12)),
                         alignment: .top)
        )
    }

    // MARK: - Panels

    @ViewBuilder
    private var panel: some View {
        switch activeTab {
        case .preset: presetPanel
        case .light: lightPanel
        case .color: colorPanel
        case .texture: texturePanel
        case .grain: grainPanel
        case .blur: blurPanel
        case .date: datePanel
        case .frame: framePanel
        case .ratio: ratioPanel
        }
    }

    private var presetPanel: some View {
        VStack(alignment: .leading, spacing: WaSpacing.s) {
            sectionLabel("プリセット")
            PresetPickerView(
                presets: PresetCatalog.all,
                selectedID: Binding(get: { viewModel.presetID },
                                    set: { viewModel.presetID = $0 }),
                isPro: SubscriptionState.shared.isPro,
                onSelect: { _ in }
            )
            .frame(height: 80)
        }
        .padding(.top, WaSpacing.s)
    }

    private var lightPanel: some View {
        sliderStack {
            slider("露出", value: bind(\.adjustment.exposure), range: -1...1)
            slider("明度", value: bind(\.adjustment.brightness), range: -1...1)
            slider("コントラスト", value: bind(\.adjustment.contrast), range: -1...1)
            slider("ハイライト", value: bind(\.adjustment.highlights), range: -1...1)
            slider("シャドウ", value: bind(\.adjustment.shadows), range: -1...1)
        }
    }

    private var colorPanel: some View {
        sliderStack {
            slider("彩度", value: bind(\.adjustment.saturation), range: -1...1)
            slider("自然な彩度", value: bind(\.adjustment.vibrance), range: -1...1)
            slider("色温度", value: bind(\.adjustment.warmth), range: -1...1)
            slider("色合い", value: bind(\.adjustment.tint), range: -1...1)
        }
    }

    private var texturePanel: some View {
        sliderStack {
            slider("テクスチャ", value: bind(\.adjustment.texture), range: -1...1)
            slider("明瞭度", value: bind(\.adjustment.clarity), range: -1...1)
            slider("フェード", value: bind(\.adjustment.fade), range: 0...1)
            slider("周辺減光", value: bind(\.adjustment.vignette), range: -1...1)
        }
    }

    private var grainPanel: some View {
        sliderStack {
            slider("粒子量", value: Binding(get: { viewModel.grain.amount },
                                       set: { viewModel.grain.amount = $0 }), range: 0...1)
            slider("粒子サイズ", value: Binding(get: { viewModel.grain.size },
                                          set: { viewModel.grain.size = $0 }), range: 0...1)
            Toggle("モノクロ粒子", isOn: Binding(get: { viewModel.grain.monochrome },
                                          set: { viewModel.grain.monochrome = $0 }))
                .tint(WaColor.shu)
                .foregroundStyle(WaColor.washi)
                .font(WaTypography.body(13))
        }
    }

    private var blurPanel: some View {
        sliderStack {
            slider("ぼかし", value: Binding(get: { viewModel.blur.amount },
                                       set: { viewModel.blur.amount = $0 }), range: 0...1)
            slider("グロー", value: Binding(get: { viewModel.blur.glow },
                                        set: { viewModel.blur.glow = $0 }), range: 0...1)
        }
    }

    private var datePanel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: WaSpacing.s) {
                sectionLabel("日付スタンプ")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: WaSpacing.s) {
                        ForEach(DateStampStyle.allCases) { style in
                            imageChip(thumb: PresetThumbnailService.shared.dateThumbnails[style],
                                      label: style.displayNameKeyAsLocalized,
                                      selected: viewModel.dateStamp.style == style) {
                                viewModel.dateStamp.style = style
                            }
                        }
                    }
                    .padding(.horizontal, WaSpacing.m)
                }

                if viewModel.dateStamp.style != .none {
                    sectionLabel("位置").padding(.top, 4)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: WaSpacing.s) {
                            ForEach(DateStampPosition.allCases) { pos in
                                chipButton(pos.displayNameKeyAsLocalized, selected: viewModel.dateStamp.position == pos) {
                                    viewModel.dateStamp.position = pos
                                }
                            }
                        }
                        .padding(.horizontal, WaSpacing.m)
                    }
                    sectionLabel("向き").padding(.top, 4)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: WaSpacing.s) {
                            ForEach(DateStampRotation.allCases) { rot in
                                chipButton(rot.displayNameKeyAsLocalized, selected: viewModel.dateStamp.rotation == rot) {
                                    viewModel.dateStamp.rotation = rot
                                }
                            }
                        }
                        .padding(.horizontal, WaSpacing.m)
                    }

                    // v1.6: サイズスライダー（無料）
                    sectionLabel("サイズ").padding(.top, 4)
                    HStack {
                        Slider(value: Binding(get: { viewModel.dateStamp.scale },
                                              set: { viewModel.dateStamp.scale = $0 }),
                               in: 0.5...1.5)
                            .tint(WaColor.shu)
                        Text(String(format: "%.2f", viewModel.dateStamp.scale))
                            .font(WaTypography.mono(11))
                            .foregroundStyle(WaColor.kinari.opacity(0.7))
                            .frame(width: 48, alignment: .trailing)
                            .monospacedDigit()
                    }
                    .padding(.horizontal, WaSpacing.m)

                    // v1.6: フォント / カラーは Pro 限定
                    dateProCustomSection
                }
            }
            .padding(.top, WaSpacing.s)
            .padding(.bottom, WaSpacing.l)
        }
    }

    /// v1.6: 日付の Pro 限定カスタマイズ（フォント / カラー）
    @ViewBuilder
    private var dateProCustomSection: some View {
        let isPro = subscription.isPro

        sectionLabel("フォント", locked: !isPro).padding(.top, 6)
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: WaSpacing.s) {
                chipButton("既定", selected: viewModel.dateStamp.customFont == nil) {
                    if isPro {
                        viewModel.dateStamp.customFont = nil
                    } else {
                        showsPaywall = true
                    }
                }
                ForEach(DateStampFont.allCases) { font in
                    chipButton(font.displayNameKeyAsLocalized,
                               selected: viewModel.dateStamp.customFont == font) {
                        if isPro {
                            viewModel.dateStamp.customFont = font
                        } else {
                            showsPaywall = true
                        }
                    }
                }
            }
            .padding(.horizontal, WaSpacing.m)
        }

        sectionLabel("カラー", locked: !isPro).padding(.top, 6)
        HStack(spacing: WaSpacing.m) {
            Toggle("カスタム色を使う", isOn: Binding(
                get: { viewModel.dateStamp.useCustomColor },
                set: { newValue in
                    if isPro {
                        viewModel.dateStamp.useCustomColor = newValue
                    } else {
                        showsPaywall = true
                    }
                }))
                .tint(WaColor.shu)
                .foregroundStyle(WaColor.washi)
                .font(WaTypography.body(12))
                .allowsHitTesting(isPro) // v1.6 (R1-03): Pro 未加入でもタップで paywall フィードバックを出すため hit させるオーバーレイを外侧に上載せし、ここは Toggle 自体で処理。

            ColorPicker("", selection: Binding(
                get: { Color(red: Double((viewModel.dateStamp.colorHex >> 16) & 0xFF) / 255.0,
                             green: Double((viewModel.dateStamp.colorHex >> 8) & 0xFF) / 255.0,
                             blue: Double(viewModel.dateStamp.colorHex & 0xFF) / 255.0) },
                set: { newColor in
                    guard isPro else { showsPaywall = true; return }
                    viewModel.dateStamp.colorHex = Self.hexFromColor(newColor)
                }), supportsOpacity: false)
                .labelsHidden()
                .allowsHitTesting(isPro)
                .opacity(isPro ? 1.0 : 0.45)
                .frame(width: 36, height: 28)
        }
        // v1.6 (R1-03): Pro 未加入時はセクション全体にタップ → paywall を出す。
        .contentShape(Rectangle())
        .onTapGesture {
            if !isPro { showsPaywall = true }
        }
        .padding(.horizontal, WaSpacing.m)
    }

    private var framePanel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: WaSpacing.s) {
                sectionLabel("フレーム")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: WaSpacing.s) {
                        ForEach(FrameStyle.allCases) { style in
                            imageChip(thumb: PresetThumbnailService.shared.frameThumbnails[style],
                                      label: style.displayNameKeyAsLocalized,
                                      selected: viewModel.frame.style == style) {
                                viewModel.frame.style = style
                            }
                        }
                    }
                    .padding(.horizontal, WaSpacing.m)
                }

                if viewModel.frame.style != .none {
                    // v1.6: 枠サイズ倍率
                    sectionLabel("枠サイズ").padding(.top, 4)
                    HStack {
                        Slider(value: Binding(get: { viewModel.frame.borderSizeMultiplier },
                                              set: { viewModel.frame.borderSizeMultiplier = $0 }),
                               in: 0.5...2.0)
                            .tint(WaColor.shu)
                        Text(String(format: "%.2f", viewModel.frame.borderSizeMultiplier))
                            .font(WaTypography.mono(11))
                            .foregroundStyle(WaColor.kinari.opacity(0.7))
                            .frame(width: 48, alignment: .trailing)
                            .monospacedDigit()
                    }
                    .padding(.horizontal, WaSpacing.m)

                    // v1.6: 背景色オーバーライド
                    sectionLabel("背景色").padding(.top, 6)
                    HStack(spacing: WaSpacing.m) {
                        Toggle("カスタム背景色", isOn: Binding(
                            get: { viewModel.frame.backgroundColorHex != nil },
                            set: { newValue in
                                if newValue {
                                    // v1.6 (R1-04): OFF→ON で前回選択色を復元。
                                    viewModel.frame.backgroundColorHex = lastFrameBgHex
                                } else {
                                    if let cur = viewModel.frame.backgroundColorHex {
                                        lastFrameBgHex = cur
                                    }
                                    viewModel.frame.backgroundColorHex = nil
                                }
                            }))
                            .tint(WaColor.shu)
                            .foregroundStyle(WaColor.washi)
                            .font(WaTypography.body(12))

                        ColorPicker("", selection: Binding(
                            get: {
                                let hex = viewModel.frame.backgroundColorHex ?? lastFrameBgHex
                                return Color(red: Double((hex >> 16) & 0xFF) / 255.0,
                                             green: Double((hex >> 8) & 0xFF) / 255.0,
                                             blue: Double(hex & 0xFF) / 255.0)
                            },
                            set: { newColor in
                                let hex = Self.hexFromColor(newColor)
                                lastFrameBgHex = hex
                                // v1.6 (R1-04): 色を選んだら自動でカスタム背景色を ON にする（直感的だがら）。
                                viewModel.frame.backgroundColorHex = hex
                            }), supportsOpacity: false)
                            .labelsHidden()
                            .frame(width: 36, height: 28)
                    }
                    .padding(.horizontal, WaSpacing.m)

                    // v1.6: キャプション（polaroid / postcardJP のみ意味あり）
                    if viewModel.frame.style == .polaroid || viewModel.frame.style == .postcardJP {
                        sectionLabel("キャプション").padding(.top, 6)
                        TextField("", text: Binding(get: { viewModel.frame.caption },
                                                    set: { viewModel.frame.caption = $0 }),
                                  prompt: Text("キャプションを入力").foregroundStyle(WaColor.kinari.opacity(0.4)))
                            .textFieldStyle(.plain)
                            .font(WaTypography.body(13))
                            .foregroundStyle(WaColor.washi)
                            .padding(.horizontal, WaSpacing.s)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: WaCorner.s, style: .continuous)
                                    .fill(.black.opacity(0.4))
                            )
                            .padding(.horizontal, WaSpacing.m)
                    }
                }
            }
            .padding(.top, WaSpacing.s)
            .padding(.bottom, WaSpacing.l)
        }
    }

    /// 画像付きチップ（フレーム/日付スタンプ用、v1.1）
    private func imageChip(thumb: UIImage?,
                           label: LocalizedStringKey,
                           selected: Bool,
                           action: @escaping () -> Void) -> some View {
        Button {
            WaHaptics.selection()
            action()
        } label: {
            VStack(spacing: 3) {
                ZStack {
                    if let thumb {
                        Image(uiImage: thumb)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Rectangle().fill(WaColor.sumi.opacity(0.6))
                    }
                }
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: WaCorner.s, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: WaCorner.s, style: .continuous)
                        .stroke(selected ? WaColor.shu : WaColor.washi.opacity(0.18),
                                lineWidth: selected ? 2 : 0.5)
                )
                Text(label)
                    .font(WaTypography.caption(9))
                    .foregroundStyle(selected ? WaColor.washi : WaColor.kinari.opacity(0.7))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: 76)
            }
        }
        .buttonStyle(.plain)
    }

    private var ratioPanel: some View {
        VStack(alignment: .leading, spacing: WaSpacing.s) {
            sectionLabel("比率")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: WaSpacing.s) {
                    ForEach(ExportRatio.allCases) { r in
                        chipButton(r.displayNameKeyAsLocalized, selected: viewModel.ratio == r) {
                            viewModel.ratio = r
                        }
                    }
                }
                .padding(.horizontal, WaSpacing.m)
            }
        }
        .padding(.top, WaSpacing.s)
    }

    // MARK: - Reusable UI

    private func sliderStack<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ScrollView {
            VStack(spacing: WaSpacing.s) {
                content()
            }
            .padding(.horizontal, WaSpacing.m)
            .padding(.top, WaSpacing.s)
        }
    }

    private func sectionLabel(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(WaTypography.caption(10))
            .foregroundStyle(WaColor.kinari.opacity(0.7))
            .tracking(4)
            .padding(.horizontal, WaSpacing.m)
    }

    /// Pro ロック付きセクション見出し。`locked=true` のとき鍵アイコンを併記する。
    private func sectionLabel(_ text: LocalizedStringKey, locked: Bool) -> some View {
        HStack(spacing: 6) {
            Text(text)
                .font(WaTypography.caption(10))
                .foregroundStyle(WaColor.kinari.opacity(0.7))
                .tracking(4)
            if locked {
                Image(systemName: "lock.fill")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(WaColor.kincha)
                    .accessibilityLabel(Text("Pro", comment: "Pro 限定機能を示す鍵アイコンの説明"))
            }
        }
        .padding(.horizontal, WaSpacing.m)
    }

    private func slider(_ title: LocalizedStringKey, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        HStack {
            Text(title)
                .font(WaTypography.body(12))
                .foregroundStyle(WaColor.washi)
                .frame(width: 90, alignment: .leading)
            Slider(value: value, in: range)
                .tint(WaColor.shu)
            Text(String(format: "%+.2f", value.wrappedValue))
                .font(WaTypography.mono(11))
                .foregroundStyle(WaColor.kinari.opacity(0.7))
                .frame(width: 48, alignment: .trailing)
                .monospacedDigit()
        }
    }

    private func chipButton(_ label: LocalizedStringKey, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            WaHaptics.selection()
            action()
        } label: {
            Text(label)
                .font(WaTypography.body(12))
                .foregroundStyle(selected ? WaColor.washi : WaColor.kinari.opacity(0.7))
                .padding(.horizontal, WaSpacing.m)
                .padding(.vertical, WaSpacing.xs)
                .background(
                    RoundedRectangle(cornerRadius: WaCorner.s, style: .continuous)
                        .fill(selected ? WaColor.shu.opacity(0.95) : Color.black.opacity(0.4))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: WaCorner.s, style: .continuous)
                        .stroke(WaColor.washi.opacity(selected ? 0 : 0.18), lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
    }

    /// EditViewModel.adjustment などの値を、各 sub-property レベルで Binding に変換する。
    private func bind(_ keyPath: WritableKeyPath<EditViewModel, Double>) -> Binding<Double> {
        Binding(
            get: { viewModel[keyPath: keyPath] },
            set: { viewModel[keyPath: keyPath] = $0 }
        )
    }

    /// v1.6: SwiftUI Color → 0xRRGGBB 変換ヘルパ。
    /// UIColor 経由で sRGB に変換し、各成分を [0,1] にクランプしてから 8bit 整数化する。
    static func hexFromColor(_ color: Color) -> UInt32 {
        let ui = UIColor(color)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        let R = UInt32(min(max(r, 0), 1) * 255)
        let G = UInt32(min(max(g, 0), 1) * 255)
        let B = UInt32(min(max(b, 0), 1) * 255)
        return (R << 16) | (G << 8) | B
    }

    // MARK: - Save

    private func save(asNew: Bool = true) async {
        // v1.6 (P4-03): 連打による二重保存を防ぐ。
        guard saveStatus != .saving else { return }
        if permissions.photoStatus == .unknown {
            _ = await permissions.requestPhotoLibraryAddOnly()
        }
        saveStatus = .saving
        let final = await viewModel.exportFinalImage()

        // 1. アプリ内アルバムにメタデータ付きで保存
        let metadata = PhotoMetadata(
            adjustment: viewModel.adjustment,
            grain: viewModel.grain,
            blur: viewModel.blur,
            dateStamp: viewModel.dateStamp,
            frame: viewModel.frame,
            ratio: viewModel.ratio
        )
        do {
            let repo = PhotoRepository(modelContext: modelContext)
            if !asNew, let existing = existingPhoto {
                try repo.update(existing,
                                edited: final,
                                presetID: viewModel.presetID,
                                metadata: metadata)
            } else {
                _ = try repo.save(original: viewModel.original,
                                  edited: final,
                                  presetID: viewModel.presetID,
                                  metadata: metadata)
            }
        } catch {
            print("album save error: \(error)")
        }

        // 2. 設定で ON のときのみ iPhone の「写真」アプリにも保存する。
        //    v1.2 よりデフォルト OFF（プライバシー重視）。
        if AppSettings.shared.autoSaveToPhotos,
           permissions.photoStatus == .authorized {
            do {
                try await PhotoLibraryService.save(final)
            } catch {
                saveStatus = .error(error.localizedDescription)
                WaHaptics.warning()
                return
            }
        }

        saveStatus = .saved
        WaHaptics.success()

        // v1.3: 保存件数をインクリメントし、節目（1/10/30/100 枚目）で
        //       App Store レビュー要求ダイアログを出す。
        ReviewRequestService.registerSaveAndRequestIfNeeded()

        try? await Task.sleep(nanoseconds: 1_000_000_000)
        dismiss()
        onClose()
    }
}
