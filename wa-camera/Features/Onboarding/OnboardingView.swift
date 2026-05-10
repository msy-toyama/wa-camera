//
//  OnboardingView.swift
//  和カメラ - プレミアム・オンボーディング (v2.0)
//
//  世界最高峰の和風カメラアプリに相応しい、映画的なオンボーディング体験。
//
//  共通レイヤー（全ページ）:
//   - 和紙テクスチャ背景
//   - 動く霞（mist）グラデーション
//   - 落下する桜の花びら（Canvas + TimelineView）
//   - 微かに漂う金粉
//
//  ページ:
//   1. 言語選択 — 「選」墨絵風タイトル + フェードインカード
//   2. ようこそ — 円相（enso）墨ストローク + 「和」ブラシワイプ + 金継ぎ線
//   3. プリセット — 3D 視差カルーセル
//   4. 編集 — Before/After ワイプ + 動くスライダー
//   5. アルバム — 千鳥スプリングリビール
//   6. カメラ許可 — 回転絞り目盛り + 朱の呼吸グロー
//

import SwiftUI

struct OnboardingView: View {
    @Binding var isPresented: Bool
    @State private var page: Int = 0
    @State private var permissions = PermissionManager()
    @State private var languageService = LanguageService.shared

    @State private var ensoProgress: CGFloat = 0
    @State private var brushProgress: CGFloat = 0
    @State private var kintsugiReveal: CGFloat = 0
    @State private var presetIndex: Int = 0
    @State private var demoSlider: Double = 0.4
    @State private var demoSlider2: Double = 0.7
    @State private var beforeAfter: CGFloat = 0
    @State private var albumReveal: Int = 0
    @State private var pulse: Bool = false
    @State private var apertureRotation: Double = 0
    @State private var titleAppear: Bool = false

    private let totalPages = 6

    var body: some View {
        ZStack {
            WaTextureBackground(tone: .washi).ignoresSafeArea()
            MistDriftLayer().ignoresSafeArea().opacity(0.85)
            SakuraPetalsLayer().ignoresSafeArea()
            GoldDustLayer().ignoresSafeArea().opacity(0.55)

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, WaSpacing.l)
                    .padding(.top, WaSpacing.l)

                ZStack {
                    Group {
                        switch page {
                        case 0: pageLanguage
                        case 1: pageWelcome
                        case 2: pagePresets
                        case 3: pageEdit
                        case 4: pageAlbum
                        default: pagePermission
                        }
                    }
                    .id(page)
                    .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .center)))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // 横スワイプで前後ページに移動
                .gesture(
                    DragGesture(minimumDistance: 40)
                        .onEnded { value in
                            let dx = value.translation.width
                            if dx < -50 {
                                Task { await advance() }
                            } else if dx > 50 {
                                goBack()
                            }
                        }
                )

                bottomButton
                    .padding(.horizontal, WaSpacing.l)
                    .padding(.bottom, WaSpacing.xl)
            }
        }
        .preferredColorScheme(.light)
        .onAppear {
            startAnimations()
        }
        .onChange(of: page) { _, _ in
            WaHaptics.selection()
            startAnimations()
        }
    }

    // MARK: - Top bar (progress + skip + chapter kanji)

    private var topBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                // 戻るボタン (page > 0 のとき表示)
                Button {
                    WaHaptics.selection()
                    goBack()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 12, weight: .semibold))
                        Text("戻る")
                            .font(WaTypography.caption(12))
                            .tracking(2)
                    }
                    .foregroundStyle(WaColor.sumi.opacity(0.6))
                    .frame(width: 64, alignment: .leading)
                }
                .buttonStyle(.plain)
                .opacity(page > 0 ? 1 : 0)
                .disabled(page == 0)
                .animation(.easeInOut(duration: 0.25), value: page)

                // インジケータ
                HStack(spacing: 6) {
                    ForEach(0..<totalPages, id: \.self) { i in
                        Capsule()
                            .fill(i <= page ? WaColor.sumi : WaColor.nezumi.opacity(0.22))
                            .frame(width: i == page ? 22 : 10, height: 3)
                            .animation(.spring(response: 0.45, dampingFraction: 0.78), value: page)
                    }
                }
                .frame(maxWidth: .infinity)

                // スキップボタン
                Button {
                    WaHaptics.selection()
                    Task { await skip() }
                } label: {
                    Text("スキップ")
                        .font(WaTypography.caption(12))
                        .foregroundStyle(WaColor.sumi.opacity(0.55))
                        .tracking(2)
                        .frame(width: 64, alignment: .trailing)
                }
                .buttonStyle(.plain)
                .opacity((page > 0 && page < totalPages - 1) ? 1 : 0)
                .disabled(!(page > 0 && page < totalPages - 1))
                .animation(.easeInOut(duration: 0.25), value: page)
            }
            HStack {
                Text(chapterKanji(for: page))
                    .font(WaTypography.title(11))
                    .foregroundStyle(WaColor.shu.opacity(0.7))
                    .tracking(8)
                Spacer()
            }
        }
    }

    private func goBack() {
        guard page > 0 else { return }
        withAnimation(.spring(response: 0.55, dampingFraction: 0.85)) {
            page -= 1
        }
    }

    private func chapterKanji(for index: Int) -> String {
        switch index {
        case 0: return "序  ・  HAJIME"
        case 1: return "壱  ・  ICHI"
        case 2: return "弐  ・  NI"
        case 3: return "参  ・  SAN"
        case 4: return "肆  ・  SHI"
        default: return "終  ・  OWARI"
        }
    }

    // MARK: - Page 1: Language

    private var pageLanguage: some View {
        VStack(spacing: WaSpacing.l) {
            Spacer(minLength: WaSpacing.m)
            ZStack {
                Circle()
                    .stroke(WaColor.sumi.opacity(0.08), lineWidth: 1)
                    .frame(width: 110, height: 110)
                Text("選")
                    .font(.system(size: 56, weight: .black, design: .serif))
                    .foregroundStyle(WaColor.sumi)
                    .opacity(titleAppear ? 1 : 0)
                    .scaleEffect(titleAppear ? 1 : 0.85)
                    .animation(.spring(response: 0.7, dampingFraction: 0.7), value: titleAppear)
            }
            VStack(spacing: 6) {
                Text("言語を選んでください")
                    .font(WaTypography.title(20))
                    .foregroundStyle(WaColor.sumi)
                    .tracking(3)
                Text("Choose your language")
                    .font(WaTypography.body(12))
                    .foregroundStyle(WaColor.sumi.opacity(0.55))
                    .tracking(1)
            }

            ScrollView {
                VStack(spacing: 6) {
                    ForEach(Array(AppLanguage.allCases.enumerated()), id: \.offset) { idx, lang in
                        languageRow(lang: lang, index: idx)
                    }
                }
                .padding(.horizontal, WaSpacing.l)
                .padding(.vertical, 4)
            }
            .frame(maxHeight: 340)
            .mask(
                LinearGradient(colors: [.clear, .black, .black, .clear],
                               startPoint: .top, endPoint: .bottom)
            )
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private func languageRow(lang: AppLanguage, index: Int) -> some View {
        let isSelected = languageService.current == lang
        Button {
            WaHaptics.selection()
            languageService.set(lang)
        } label: {
            HStack(spacing: WaSpacing.m) {
                Text(lang.flag)
                    .font(.system(size: 22))
                    .frame(width: 32, height: 28)
                Text(lang.nativeName)
                    .font(WaTypography.body(15))
                    .foregroundStyle(WaColor.sumi)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(WaColor.shu)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, WaSpacing.m)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous)
                    .fill(WaColor.washi.opacity(isSelected ? 0.95 : 0.65))
                    .shadow(color: WaColor.sumi.opacity(isSelected ? 0.10 : 0.04),
                            radius: isSelected ? 10 : 4, y: 3)
            )
            .overlay(
                RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous)
                    .stroke(isSelected ? WaColor.shu : WaColor.sumi.opacity(0.06),
                            lineWidth: isSelected ? 1.4 : 0.8)
            )
            .scaleEffect(isSelected ? 1.0 : 0.99)
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: isSelected)
        }
        .buttonStyle(.plain)
        .opacity(titleAppear ? 1 : 0)
        .offset(y: titleAppear ? 0 : 14)
        .animation(
            .spring(response: 0.55, dampingFraction: 0.85)
                .delay(0.08 + Double(index) * 0.025),
            value: titleAppear
        )
    }

    // MARK: - Page 2: Welcome

    private var pageWelcome: some View {
        VStack(spacing: WaSpacing.l) {
            Spacer()
            ZStack {
                Circle()
                    .trim(from: 0, to: ensoProgress)
                    .stroke(
                        AngularGradient(
                            gradient: Gradient(colors: [
                                WaColor.sumi,
                                WaColor.sumi.opacity(0.3),
                                WaColor.sumi
                            ]),
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-95))
                    .frame(width: 230, height: 230)
                    .blur(radius: 0.4)
                    .opacity(0.88)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [WaColor.shu.opacity(0.16), .clear],
                            center: .center, startRadius: 10, endRadius: 130
                        )
                    )
                    .frame(width: 240, height: 240)
                    .scaleEffect(ensoProgress > 0.5 ? 1 : 0.6)
                    .opacity(ensoProgress > 0.5 ? 1 : 0)
                    .animation(.easeOut(duration: 0.8), value: ensoProgress)

                Text("和")
                    .font(.system(size: 138, weight: .black, design: .serif))
                    .foregroundStyle(WaColor.sumi)
                    .mask(
                        GeometryReader { geo in
                            Rectangle()
                                .frame(width: geo.size.width * brushProgress)
                        }
                    )

                KintsugiAccentLine(progress: kintsugiReveal)
                    .frame(width: 200, height: 200)
                    .opacity(0.85)
            }
            .frame(width: 240, height: 240)

            VStack(spacing: 10) {
                Text("和カメラへようこそ")
                    .font(WaTypography.title(26))
                    .foregroundStyle(WaColor.sumi)
                    .tracking(5)
                Rectangle()
                    .fill(WaColor.shu)
                    .frame(width: kintsugiReveal * 60, height: 1.5)
                Text("日本の伝統美をまとった、\n新しいカメラ体験を。")
                    .font(WaTypography.body(14))
                    .foregroundStyle(WaColor.sumi.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .tracking(1)
                    .opacity(kintsugiReveal)
            }
            Spacer()
        }
        .padding(.horizontal, WaSpacing.xl)
    }

    // MARK: - Page 3: Presets (3D carousel)

    private var pagePresets: some View {
        VStack(spacing: WaSpacing.l) {
            Spacer()
            VStack(spacing: 10) {
                Text("表現を選ぶ")
                    .font(WaTypography.title(24))
                    .foregroundStyle(WaColor.sumi)
                    .tracking(5)
                Rectangle().fill(WaColor.shu).frame(width: 40, height: 1)
                Text("令和、平成、昭和、大正——\n10種類の時代をひと押しで。")
                    .font(WaTypography.body(13))
                    .foregroundStyle(WaColor.sumi.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .lineSpacing(5)
                    .tracking(1)
            }

            let samples = ["reiwa_clear", "showa_film", "sakura_haru", "monochrome_sumi", "taisho_roman"]
            let thumbs = PresetThumbnailService.shared
            ZStack {
                ForEach(0..<samples.count, id: \.self) { i in
                    let id = samples[i]
                    let offset = i - presetIndex
                    let absOff = abs(offset)
                    presetCard(image: thumbs.presetThumbnails[id], label: presetTitle(id))
                        .frame(width: 200, height: 260)
                        .rotation3DEffect(
                            .degrees(Double(offset) * 35),
                            axis: (x: 0, y: 1, z: 0),
                            anchor: .center,
                            perspective: 0.7
                        )
                        .offset(x: CGFloat(offset) * 80)
                        .scaleEffect(1.0 - CGFloat(absOff) * 0.08)
                        .opacity(absOff > 2 ? 0 : 1.0 - Double(absOff) * 0.25)
                        .zIndex(-Double(absOff))
                        .animation(.spring(response: 0.65, dampingFraction: 0.78), value: presetIndex)
                }
            }
            .frame(height: 280)

            VStack(spacing: 4) {
                Text(presetTitle(samples[presetIndex]))
                    .font(WaTypography.bodyBold(13))
                    .foregroundStyle(WaColor.sumi)
                    .tracking(3)
                    .id("preset-title-\(presetIndex)")
                    .transition(.opacity.combined(with: .offset(y: 4)))
                HStack(spacing: 5) {
                    ForEach(0..<samples.count, id: \.self) { i in
                        Circle()
                            .fill(i == presetIndex ? WaColor.shu : WaColor.sumi.opacity(0.18))
                            .frame(width: i == presetIndex ? 7 : 5, height: i == presetIndex ? 7 : 5)
                            .animation(.spring(response: 0.4), value: presetIndex)
                    }
                }
            }
            .animation(.easeInOut(duration: 0.3), value: presetIndex)
            Spacer()
        }
        .padding(.horizontal, WaSpacing.xl)
    }

    @ViewBuilder
    private func presetCard(image: UIImage?, label: String) -> some View {
        ZStack {
            if let img = image {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                LinearGradient(
                    colors: [WaColor.shu, WaColor.kincha, WaColor.sumi],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
            }
            LinearGradient(
                colors: [.black.opacity(0.0), .black.opacity(0.45)],
                startPoint: .center, endPoint: .bottom
            )
            VStack {
                Spacer()
                HStack {
                    Rectangle().fill(WaColor.kincha).frame(width: 18, height: 1)
                    Text(label.uppercased())
                        .font(WaTypography.mono(10))
                        .foregroundStyle(WaColor.kinari)
                        .tracking(3)
                    Spacer()
                }
                .padding(WaSpacing.m)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous)
                .stroke(WaColor.kinari.opacity(0.55), lineWidth: 0.8)
        )
        .shadow(color: WaColor.sumi.opacity(0.35), radius: 20, x: 0, y: 14)
    }

    private func presetTitle(_ id: String) -> String {
        switch id {
        case "reiwa_clear":      return "令和  Reiwa"
        case "heisei_digicam":   return "平成  Heisei"
        case "showa_film":       return "昭和  Showa"
        case "sakura_haru":      return "桜春  Sakura"
        case "monochrome_sumi":  return "墨絵  Sumi-e"
        case "taisho_roman":     return "大正  Taisho"
        default:                  return id
        }
    }

    // MARK: - Page 4: Edit demo

    private var pageEdit: some View {
        VStack(spacing: WaSpacing.l) {
            Spacer()
            VStack(spacing: 10) {
                Text("細部まで美しく")
                    .font(WaTypography.title(24))
                    .foregroundStyle(WaColor.sumi)
                    .tracking(5)
                Rectangle().fill(WaColor.shu).frame(width: 40, height: 1)
                Text("光・色・粒子・額——\n一枚を作品へと仕上げる。")
                    .font(WaTypography.body(13))
                    .foregroundStyle(WaColor.sumi.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .lineSpacing(5)
                    .tracking(1)
            }

            ZStack {
                let thumbs = PresetThumbnailService.shared
                let beforeImg = thumbs.presetThumbnails["reiwa_clear"]
                let afterImg  = thumbs.presetThumbnails["showa_film"]
                Group {
                    if let img = beforeImg {
                        Image(uiImage: img).resizable().scaledToFill()
                    } else {
                        LinearGradient(colors: [WaColor.kinari, WaColor.washi],
                                       startPoint: .top, endPoint: .bottom)
                    }
                }
                .overlay(alignment: .topLeading) {
                    Text("BEFORE")
                        .font(WaTypography.mono(9))
                        .foregroundStyle(WaColor.kinari)
                        .padding(6)
                        .background(WaColor.sumi.opacity(0.45))
                        .clipShape(Capsule())
                        .padding(8)
                }

                Group {
                    if let img = afterImg {
                        Image(uiImage: img).resizable().scaledToFill()
                    } else {
                        LinearGradient(colors: [WaColor.shu, WaColor.kincha],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                    }
                }
                .mask(
                    GeometryReader { geo in
                        Rectangle()
                            .frame(width: geo.size.width * beforeAfter)
                    }
                )
                .overlay(alignment: .topTrailing) {
                    Text("AFTER")
                        .font(WaTypography.mono(9))
                        .foregroundStyle(WaColor.kinari)
                        .padding(6)
                        .background(WaColor.shu.opacity(0.85))
                        .clipShape(Capsule())
                        .padding(8)
                        .opacity(beforeAfter)
                }

                GeometryReader { geo in
                    Rectangle()
                        .fill(WaColor.washi)
                        .frame(width: 1.5)
                        .shadow(color: .black.opacity(0.3), radius: 2)
                        .offset(x: geo.size.width * beforeAfter - 0.75)
                }
                .allowsHitTesting(false)
            }
            .frame(width: 280, height: 200)
            .clipShape(RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous)
                    .stroke(WaColor.sumi.opacity(0.10), lineWidth: 0.8)
            )
            .shadow(color: WaColor.sumi.opacity(0.15), radius: 14, y: 8)

            VStack(spacing: 10) {
                sliderRow(icon: "sun.max", value: $demoSlider, trailing: "moon")
                sliderRow(icon: "circle.grid.3x3.fill", value: $demoSlider2, trailing: "drop")
            }
            .padding(WaSpacing.m)
            .background(
                RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous)
                    .fill(WaColor.washi.opacity(0.7))
            )
            .overlay(
                RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous)
                    .stroke(WaColor.sumi.opacity(0.06), lineWidth: 0.8)
            )
            Spacer()
        }
        .padding(.horizontal, WaSpacing.xl)
    }

    @ViewBuilder
    private func sliderRow(icon: String, value: Binding<Double>, trailing: String) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(WaColor.kincha).font(.system(size: 13))
            Slider(value: value, in: 0...1)
                .tint(WaColor.shu)
                .disabled(true)
            Image(systemName: trailing).foregroundStyle(WaColor.sumi.opacity(0.5)).font(.system(size: 13))
        }
    }

    // MARK: - Page 5: Album

    private var pageAlbum: some View {
        VStack(spacing: WaSpacing.l) {
            Spacer()
            VStack(spacing: 10) {
                Text("思い出を残す")
                    .font(WaTypography.title(24))
                    .foregroundStyle(WaColor.sumi)
                    .tracking(5)
                Rectangle().fill(WaColor.shu).frame(width: 40, height: 1)
                Text("撮影直後の写真は\nアプリ内アルバムにも残ります。")
                    .font(WaTypography.body(13))
                    .foregroundStyle(WaColor.sumi.opacity(0.65))
                    .multilineTextAlignment(.center)
                    .lineSpacing(5)
                    .tracking(1)
            }

            let thumbs = PresetThumbnailService.shared
            let ids = PresetCatalog.all.prefix(9).map(\.id)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                ForEach(0..<9, id: \.self) { i in
                    let id = i < ids.count ? ids[i] : "reiwa_clear"
                    ZStack {
                        if let img = thumbs.presetThumbnails[id] {
                            Image(uiImage: img).resizable().scaledToFill()
                        } else {
                            Rectangle().fill(WaColor.shu.opacity(0.4))
                        }
                    }
                    .frame(width: 84, height: 84)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .stroke(WaColor.sumi.opacity(0.08), lineWidth: 0.5)
                    )
                    .shadow(color: WaColor.sumi.opacity(0.15), radius: 5, y: 3)
                    .opacity(i < albumReveal ? 1 : 0)
                    .scaleEffect(i < albumReveal ? 1 : 0.6)
                    .rotationEffect(.degrees(i < albumReveal ? 0 : Double((i % 2 == 0 ? 1 : -1)) * 6))
                    .animation(
                        .spring(response: 0.55, dampingFraction: 0.75)
                            .delay(Double(i) * 0.05),
                        value: albumReveal
                    )
                }
            }
            .frame(maxWidth: 280)
            Spacer()
        }
        .padding(.horizontal, WaSpacing.xl)
    }

    // MARK: - Page 6: Permission

    private var pagePermission: some View {
        VStack(spacing: WaSpacing.l) {
            Spacer()
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [WaColor.shu.opacity(0.32), WaColor.shu.opacity(0)],
                            center: .center, startRadius: 20, endRadius: 110
                        )
                    )
                    .frame(width: 220, height: 220)
                    .scaleEffect(pulse ? 1.18 : 0.92)
                    .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true), value: pulse)

                ApertureTicks()
                    .stroke(WaColor.sumi.opacity(0.45), lineWidth: 1)
                    .frame(width: 180, height: 180)
                    .rotationEffect(.degrees(apertureRotation))

                ApertureTicks(count: 36, length: 4)
                    .stroke(WaColor.sumi.opacity(0.20), lineWidth: 0.5)
                    .frame(width: 150, height: 150)
                    .rotationEffect(.degrees(-apertureRotation * 0.6))

                Circle()
                    .fill(WaColor.shu.opacity(0.10))
                    .frame(width: 120, height: 120)

                Image(systemName: "camera.aperture")
                    .font(.system(size: 60, weight: .ultraLight))
                    .foregroundStyle(WaColor.shu)
                    .scaleEffect(pulse ? 1.05 : 1.0)
                    .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true), value: pulse)
            }
            .frame(width: 220, height: 220)

            VStack(spacing: 10) {
                Text("はじめましょう")
                    .font(WaTypography.title(26))
                    .foregroundStyle(WaColor.sumi)
                    .tracking(5)
                Rectangle().fill(WaColor.shu).frame(width: 40, height: 1)
                Text("撮影のためにカメラの使用を\n許可してください。")
                    .font(WaTypography.body(14))
                    .foregroundStyle(WaColor.sumi.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineSpacing(6)
                    .tracking(1)
            }
            Spacer()
        }
        .padding(.horizontal, WaSpacing.xl)
    }

    // MARK: - Bottom button

    private var bottomButton: some View {
        let isLast = page == totalPages - 1
        return Button {
            Task { await advance() }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [WaColor.shu, WaColor.shuLight],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        )
                    )
                    .shadow(color: WaColor.shu.opacity(0.45), radius: 18, y: 10)

                RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous)
                    .stroke(WaColor.kincha.opacity(0.55), lineWidth: 0.8)
                    .padding(2)

                HStack(spacing: 10) {
                    Text(isLast ? "カメラを使う" : "次へ")
                        .font(WaTypography.bodyBold(15))
                        .foregroundStyle(WaColor.washi)
                        .tracking(4)
                    Image(systemName: isLast ? "camera.fill" : "arrow.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(WaColor.kinari)
                }
            }
            .frame(height: 54)
        }
        .buttonStyle(PressedScaleStyle())
    }

    // MARK: - Animations

    private func startAnimations() {
        titleAppear = false
        withAnimation(.easeOut(duration: 0.55).delay(0.05)) { titleAppear = true }

        switch page {
        case 1:
            ensoProgress = 0
            brushProgress = 0
            kintsugiReveal = 0
            withAnimation(.easeInOut(duration: 1.1)) { ensoProgress = 1 }
            withAnimation(.easeOut(duration: 0.9).delay(0.5)) { brushProgress = 1 }
            withAnimation(.easeOut(duration: 0.7).delay(1.3)) { kintsugiReveal = 1 }
        case 2:
            presetIndex = 0
            Task { @MainActor in
                for i in 0..<20 {
                    try? await Task.sleep(nanoseconds: 1_300_000_000)
                    if Task.isCancelled { return }
                    withAnimation { presetIndex = (i + 1) % 5 }
                }
            }
        case 3:
            demoSlider = 0.2
            demoSlider2 = 0.85
            beforeAfter = 0
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 350_000_000)
                withAnimation(.easeInOut(duration: 1.4)) { beforeAfter = 1 }
                for i in 0..<14 {
                    try? await Task.sleep(nanoseconds: 700_000_000)
                    if Task.isCancelled { return }
                    withAnimation(.easeInOut(duration: 0.6)) {
                        demoSlider = i.isMultiple(of: 2) ? 0.85 : 0.2
                        demoSlider2 = i.isMultiple(of: 2) ? 0.3 : 0.75
                    }
                    if i % 4 == 3 {
                        withAnimation(.easeInOut(duration: 0.9)) { beforeAfter = beforeAfter > 0.5 ? 0.15 : 1 }
                    }
                }
            }
        case 4:
            albumReveal = 0
            withAnimation { albumReveal = 9 }
        case 5:
            pulse = true
            apertureRotation = 0
            withAnimation(.linear(duration: 32).repeatForever(autoreverses: false)) {
                apertureRotation = 360
            }
        default:
            break
        }
    }

    // MARK: - Advance / Skip

    private func advance() async {
        if page < totalPages - 1 {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.85)) { page += 1 }
            return
        }
        if permissions.cameraStatus == .unknown {
            _ = await permissions.requestCamera()
        }
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        WaHaptics.success()
        withAnimation(.easeOut(duration: 0.4)) {
            isPresented = false
        }
    }

    private func skip() async {
        if permissions.cameraStatus == .unknown {
            _ = await permissions.requestCamera()
        }
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        WaHaptics.success()
        withAnimation(.easeOut(duration: 0.35)) {
            isPresented = false
        }
    }
}

// MARK: - Press scale style

private struct PressedScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Mist drift layer

private struct MistDriftLayer: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let dx = sin(t * 0.06) * 60
            let dy = cos(t * 0.05) * 40
            ZStack {
                RadialGradient(
                    colors: [WaColor.washi.opacity(0.0), WaColor.kinari.opacity(0.45)],
                    center: UnitPoint(x: 0.5 + dx / 600, y: 0.3 + dy / 800),
                    startRadius: 80,
                    endRadius: 480
                )
                RadialGradient(
                    colors: [WaColor.shu.opacity(0.06), .clear],
                    center: UnitPoint(x: 0.2 + dx / 800, y: 0.8 - dy / 900),
                    startRadius: 40,
                    endRadius: 360
                )
            }
            .blendMode(.plusLighter)
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Sakura petals layer

private struct SakuraPetalsLayer: View {
    let count: Int = 14
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
            Canvas { context, size in
                let now = ctx.date.timeIntervalSinceReferenceDate
                for i in 0..<count {
                    let seed = Double(i) * 11.317 + 0.3
                    let speed = 14.0 + Double(i % 5) * 6.0
                    let xBase = (sin(seed * 1.3) * 0.5 + 0.5) * size.width
                    let xWobble = sin(now * 0.5 + seed) * 28
                    let x = xBase + xWobble
                    let yLoop = (now * speed + seed * 60).truncatingRemainder(dividingBy: size.height + 120)
                    let y = yLoop - 60
                    let rot = sin(now * 0.7 + seed) * 1.1
                    let scale: CGFloat = 0.7 + CGFloat(i % 4) * 0.18
                    let opacity = 0.10 + Double(i % 3) * 0.06

                    var petal = Path()
                    petal.move(to: .zero)
                    petal.addQuadCurve(
                        to: CGPoint(x: 4 * scale, y: 12 * scale),
                        control: CGPoint(x: 7 * scale, y: 4 * scale)
                    )
                    petal.addQuadCurve(
                        to: .zero,
                        control: CGPoint(x: -3 * scale, y: 6 * scale)
                    )

                    var transform = CGAffineTransform.identity
                    transform = transform.translatedBy(x: x, y: y)
                    transform = transform.rotated(by: rot)
                    let shape = petal.applying(transform)
                    context.fill(shape, with: .color(WaColor.shu.opacity(opacity)))
                    context.stroke(shape, with: .color(WaColor.shu.opacity(opacity + 0.05)), lineWidth: 0.4)
                }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Gold dust layer

private struct GoldDustLayer: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { ctx in
            Canvas { context, size in
                let now = ctx.date.timeIntervalSinceReferenceDate
                let count = 26
                for i in 0..<count {
                    let seed = Double(i) * 5.171
                    let x = (sin(now * 0.12 + seed) * 0.5 + 0.5) * size.width
                    let y = ((cos(now * 0.18 + seed * 1.3) * 0.5 + 0.5) * size.height
                             + now * 6).truncatingRemainder(dividingBy: size.height)
                    let r = 0.4 + (sin(now + seed) * 0.5 + 0.5) * 1.6
                    let alpha = 0.18 + (sin(now * 1.4 + seed) * 0.5 + 0.5) * 0.25
                    let rect = CGRect(x: x, y: y, width: r, height: r)
                    context.fill(Path(ellipseIn: rect), with: .color(WaColor.kincha.opacity(alpha)))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Kintsugi accent line

private struct KintsugiAccentLine: View {
    var progress: CGFloat
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            Path { path in
                path.move(to: CGPoint(x: w * 0.05, y: h * 0.62))
                path.addCurve(
                    to: CGPoint(x: w * 0.95, y: h * 0.42),
                    control1: CGPoint(x: w * 0.30, y: h * 0.30),
                    control2: CGPoint(x: w * 0.62, y: h * 0.72)
                )
            }
            .trim(from: 0, to: progress)
            .stroke(
                LinearGradient(
                    colors: [WaColor.kincha.opacity(0.85), WaColor.kincha, WaColor.kincha.opacity(0.6)],
                    startPoint: .leading, endPoint: .trailing
                ),
                style: StrokeStyle(lineWidth: 1.6, lineCap: .round)
            )
            .shadow(color: WaColor.kincha.opacity(0.6), radius: 4)
        }
    }
}

// MARK: - Aperture ticks shape

private struct ApertureTicks: Shape {
    var count: Int = 24
    var length: CGFloat = 8
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        for i in 0..<count {
            let angle = (CGFloat(i) / CGFloat(count)) * .pi * 2
            let outer = CGPoint(
                x: center.x + cos(angle) * radius,
                y: center.y + sin(angle) * radius
            )
            let inner = CGPoint(
                x: center.x + cos(angle) * (radius - length),
                y: center.y + sin(angle) * (radius - length)
            )
            path.move(to: inner)
            path.addLine(to: outer)
        }
        return path
    }
}
