//
//  WaTextureBackground.swift
//  和カメラ - 和紙風の背景テクスチャ
//

import SwiftUI

/// ほのかな和紙テクスチャ風の背景。和紙色 + 微細なノイズ + 控えめなビネット。
struct WaTextureBackground: View {
    var tone: Tone = .washi

    enum Tone {
        case washi   // 明るい和紙
        case sumi    // 暗い墨
    }

    var body: some View {
        ZStack {
            base
            noise
            vignette
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var base: some View {
        switch tone {
        case .washi:
            LinearGradient(
                colors: [WaColor.washi, WaColor.kinari],
                startPoint: .top,
                endPoint: .bottom
            )
        case .sumi:
            LinearGradient(
                colors: [WaColor.shikkoku, WaColor.sumi],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private var noise: some View {
        Canvas { context, size in
            // ごく軽いノイズ。決定論的なシードで描画
            var generator = SeededRandom(seed: 0xC0FFEE)
            let dotCount = Int(size.width * size.height / 600)
            let dotColor: Color = (tone == .washi) ? .black.opacity(0.04) : .white.opacity(0.03)
            for _ in 0..<dotCount {
                let x = CGFloat(generator.next()) * size.width
                let y = CGFloat(generator.next()) * size.height
                let r = CGFloat(generator.next()) * 0.6 + 0.2
                let rect = CGRect(x: x, y: y, width: r, height: r)
                context.fill(Path(ellipseIn: rect), with: .color(dotColor))
            }
        }
        .blendMode(.plusDarker)
        .opacity(tone == .washi ? 0.7 : 0.4)
    }

    private var vignette: some View {
        RadialGradient(
            colors: tone == .washi
                ? [.clear, Color.black.opacity(0.10)]
                : [.clear, Color.black.opacity(0.45)],
            center: .center,
            startRadius: 200,
            endRadius: 700
        )
    }
}

/// 簡易な決定論的乱数（テクスチャ生成のフリッカー防止に使用）
private struct SeededRandom {
    private var state: UInt64
    init(seed: UInt64) { self.state = seed | 1 }
    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double((state >> 11) & 0x1F_FFFF_FFFF_FFFF) / Double(1 << 53)
    }
}

#Preview("Washi") {
    WaTextureBackground(tone: .washi)
}

#Preview("Sumi") {
    WaTextureBackground(tone: .sumi)
}
