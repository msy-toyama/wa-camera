//
//  FilterPipeline.swift
//  和カメラ - Core Image を使った統一画像処理パイプライン (v1.1)
//
//  v1.1 変更点:
//   - applyForPreview / applyForExport を 単一の apply(...) に統合。
//     プレビューと書き出しで完全に同じ結果になり、ユーザーが
//     「編集中の見た目と保存後の差」を感じない。
//   - PresetEffects 拡張に対応:
//       sharpen / bloom / horizontalJitter / duotone /
//       paperTexture / R/G/B チャンネルブースト
//

import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation

/// プリセットと追加調整値の合成入力
struct FilterInput: Sendable {
    let preset: CameraPreset
    /// プリセット適用後にユーザーが追加で動かしたスライダー値
    let userAdjustment: ImageAdjustment
    let userGrain: GrainSetting?
    let userBlur: BlurSetting?

    nonisolated init(preset: CameraPreset,
                      userAdjustment: ImageAdjustment = .identity,
                      userGrain: GrainSetting? = nil,
                      userBlur: BlurSetting? = nil) {
        self.preset = preset
        self.userAdjustment = userAdjustment
        self.userGrain = userGrain
        self.userBlur = userBlur
    }

    /// バックグラウンドキューからも呼べるよう nonisolated な明示エイリアス。
    nonisolated static func make(preset: CameraPreset,
                                  userAdjustment: ImageAdjustment = .identity,
                                  userGrain: GrainSetting? = nil,
                                  userBlur: BlurSetting? = nil) -> FilterInput {
        FilterInput(preset: preset,
                    userAdjustment: userAdjustment,
                    userGrain: userGrain,
                    userBlur: userBlur)
    }
    /// 最終的に適用される値（プリセット + ユーザー）
    nonisolated var combinedAdjustment: ImageAdjustment {
        var a = preset.adjustment
        a.exposure   = clamp(a.exposure   + userAdjustment.exposure)
        a.brightness = clamp(a.brightness + userAdjustment.brightness)
        a.contrast   = clamp(a.contrast   + userAdjustment.contrast)
        a.highlights = clamp(a.highlights + userAdjustment.highlights)
        a.shadows    = clamp(a.shadows    + userAdjustment.shadows)
        a.saturation = clamp(a.saturation + userAdjustment.saturation)
        a.vibrance   = clamp(a.vibrance   + userAdjustment.vibrance)
        a.warmth     = clamp(a.warmth     + userAdjustment.warmth)
        a.tint       = clamp(a.tint       + userAdjustment.tint)
        a.texture    = clamp(a.texture  + userAdjustment.texture)
        a.clarity    = clamp(a.clarity  + userAdjustment.clarity)
        a.fade       = clamp01(a.fade     + userAdjustment.fade)
        a.vignette   = clamp(a.vignette + userAdjustment.vignette)
        return a
    }

    nonisolated var combinedGrain: GrainSetting {
        guard let user = userGrain else { return preset.grain }
        var g = preset.grain
        // v1.5: BlurSetting と同じく加算式に統一。ユーザーを 0 にしてもプリセット値がそのまま使われる。
        g.amount = clamp01(g.amount + user.amount)
        g.size = clamp01(g.size + user.size)
        g.roughness = clamp01(g.roughness + user.roughness)
        g.monochrome = user.monochrome || g.monochrome
        return g
    }

    nonisolated var combinedBlur: BlurSetting {
        guard let user = userBlur else { return preset.blur }
        return BlurSetting(amount: clamp01(preset.blur.amount + user.amount),
                           glow: clamp01(preset.blur.glow + user.glow))
    }

    nonisolated private func clamp(_ v: Double) -> Double { min(max(v, -1), 1) }
    nonisolated private func clamp01(_ v: Double) -> Double { min(max(v, 0), 1) }
}

/// Core Image フィルタ処理本体（統一パイプライン）
struct FilterPipeline: Sendable {

    // MARK: - Public API

    /// 統一画像処理パイプライン。プレビューと書き出しで同じ結果を返す。
    /// 旧 applyForExport / applyForPreview の置き換え。
    nonisolated static func apply(_ image: CIImage, input: FilterInput) -> CIImage {
        var ci = image
        // 1. 基本トーン
        ci = applyTone(ci, adj: input.combinedAdjustment)
        // 2. プリセット固有のチャンネル発色（時代再現）
        ci = applyChannelBoost(ci, fx: input.preset.effects)
        // 3. デュオトーン（大正浪漫など）
        if input.preset.effects.duotoneEnabled {
            ci = applyDuotone(ci,
                              shadowHex: input.preset.effects.duotoneShadowHex,
                              highlightHex: input.preset.effects.duotoneHighlightHex)
        }
        // 4. シャープネス（CCD カメラ再現）
        if input.preset.effects.sharpen > 0.001 {
            ci = applySharpen(ci, amount: input.preset.effects.sharpen)
        }
        // 5. ブルーム（夜景・夏祭り）
        if input.preset.effects.bloom > 0.001 {
            ci = applyBloom(ci, amount: input.preset.effects.bloom)
        }
        // 5b. 色収差（紫フリンジ）— 平成 CCD 等
        if input.preset.effects.chromaticAberration > 0.001 {
            ci = applyChromaticAberration(ci,
                                          amount: input.preset.effects.chromaticAberration * 0.45)
        }
        // 6. ぼかし / グロー
        if input.combinedBlur.amount > 0 || input.combinedBlur.glow > 0 {
            ci = applyBlur(ci, blur: input.combinedBlur)
        }
        // 7. ビネット（正値=四隅暗、負値=中心暗い逆ビネット、v1.4）
        if abs(input.combinedAdjustment.vignette) > 0.001 {
            ci = applySignedVignette(ci, amount: input.combinedAdjustment.vignette)
        }
        // 8. 紙質感（大正浪漫など）
        if input.preset.effects.paperTexture > 0.001 {
            ci = applyPaperTexture(ci, amount: input.preset.effects.paperTexture)
        }
        // 8b. ライトリーク（昭和フィルム等）
        if input.preset.effects.lightLeak > 0.001 {
            ci = applyLightLeak(ci, amount: input.preset.effects.lightLeak)
        }
        // 9. VHS ノイズ
        if let vhs = input.preset.vhs {
            ci = applyVHSFull(ci, vhs: vhs)
        }
        // 10. 水平ジッタ（VHS）
        if input.preset.effects.horizontalJitter > 0.001 {
            ci = applyHorizontalJitter(ci, amount: input.preset.effects.horizontalJitter)
        }
        // 11. 粒子
        if input.combinedGrain.amount > 0 {
            ci = applyGrain(ci, grain: input.combinedGrain)
        }
        return ci.cropped(to: image.extent)
    }

    /// 旧 API 互換（CameraView Metal プレビューで利用）。統一 apply に委譲。
    nonisolated static func applyForPreview(_ image: CIImage, input: FilterInput) -> CIImage {
        apply(image, input: input)
    }

    /// 旧 API 互換（書き出し）。統一 apply に委譲。
    nonisolated static func applyForExport(_ image: CIImage, input: FilterInput) -> CIImage {
        apply(image, input: input)
    }

    // MARK: - Tone

    private nonisolated static func applyTone(_ image: CIImage, adj: ImageAdjustment) -> CIImage {
        var ci = image

        if abs(adj.exposure) > 0.001 {
            let f = CIFilter.exposureAdjust()
            f.inputImage = ci
            f.ev = Float(adj.exposure * 2.0)
            ci = f.outputImage ?? ci
        }

        if abs(adj.warmth) > 0.001 || abs(adj.tint) > 0.001 {
            let f = CIFilter.temperatureAndTint()
            f.inputImage = ci
            f.neutral = CIVector(x: 6500, y: 0)
            f.targetNeutral = CIVector(x: 6500 + CGFloat(adj.warmth) * 1500,
                                       y: CGFloat(adj.tint) * 50)
            ci = f.outputImage ?? ci
        }

        if abs(adj.highlights) > 0.001 || abs(adj.shadows) > 0.001 {
            let f = CIFilter.highlightShadowAdjust()
            f.inputImage = ci
            // v1.6 (P1-01): adj.highlights ∈ [-1, 1] のとき式の値域は [0.3, 1.7] となり
            // CIHighlightShadowAdjust.inputHighlightAmount の有効範囲 [0, 1] を超えるため clamp。
            f.highlightAmount = Float(min(1.0, max(0.0, 1.0 - adj.highlights * 0.7)))
            f.shadowAmount = Float(min(1.0, max(0.0, adj.shadows * 0.7)))
            ci = f.outputImage ?? ci
        }

        if abs(adj.brightness) > 0.001 || abs(adj.contrast) > 0.001 || abs(adj.saturation) > 0.001 {
            let f = CIFilter.colorControls()
            f.inputImage = ci
            f.brightness = Float(adj.brightness * 0.3)
            f.contrast = Float(1.0 + adj.contrast * 0.5)
            f.saturation = Float(1.0 + adj.saturation)
            ci = f.outputImage ?? ci
        }

        if abs(adj.vibrance) > 0.001 {
            let f = CIFilter.vibrance()
            f.inputImage = ci
            f.amount = Float(adj.vibrance)
            ci = f.outputImage ?? ci
        }

        // v1.4: texture / clarity の符号付き処理。
        // 正値=unsharpMask でシャープ化、負値=gaussianBlur をブレンドしてふんわり化。
        // v1.5: 両方を加算して -1...1 にクランプ。
        // 「テクスチャ」と「明瞭度」の両方を同時に動かしても両者の効果が足し算されるようにする。
        let signedSharp = min(max(adj.texture + adj.clarity, -1.0), 1.0)
        if signedSharp > 0.001 {
            let f = CIFilter.unsharpMask()
            f.inputImage = ci
            f.intensity = Float(signedSharp * 0.6)
            f.radius = Float(2.0 + signedSharp * 4.0)
            ci = f.outputImage ?? ci
        } else if signedSharp < -0.001 {
            ci = applySoftBlend(ci, amount: -signedSharp)
        }

        if adj.fade > 0.001 {
            ci = applyFade(ci, amount: adj.fade)
        }

        return ci
    }

    /// gaussianBlur をかけた像を `amount` の比率で原画にブレンドして「ふんわり」化する。
    /// `amount` は 0〜1（負値は呼び出し側で反転済み）。
    /// 0.0 で完全な原画、1.0 で 70% blur がオーバーレイされた柔らかい像。
    private nonisolated static func applySoftBlend(_ image: CIImage, amount: Double) -> CIImage {
        let blur = CIFilter.gaussianBlur()
        blur.inputImage = image.clampedToExtent()
        blur.radius = Float(1.0 + amount * 8.0)
        guard let blurred = blur.outputImage?.cropped(to: image.extent) else { return image }
        let alpha = CGFloat(min(1.0, amount * 0.7))
        let matrix = CIFilter.colorMatrix()
        matrix.inputImage = blurred
        matrix.aVector = CIVector(x: 0, y: 0, z: 0, w: alpha)
        guard let masked = matrix.outputImage else { return image }
        let composite = CIFilter.sourceOverCompositing()
        composite.inputImage = masked
        composite.backgroundImage = image
        return composite.outputImage?.cropped(to: image.extent) ?? image
    }

    private nonisolated static func applyFade(_ image: CIImage, amount: Double) -> CIImage {
        let lift = CGFloat(amount * 0.18)
        let f = CIFilter.colorMatrix()
        f.inputImage = image
        f.rVector = CIVector(x: 1, y: 0, z: 0, w: 0)
        f.gVector = CIVector(x: 0, y: 1, z: 0, w: 0)
        f.bVector = CIVector(x: 0, y: 0, z: 1, w: 0)
        f.aVector = CIVector(x: 0, y: 0, z: 0, w: 1)
        f.biasVector = CIVector(x: lift, y: lift, z: lift, w: 0)
        return f.outputImage ?? image
    }

    // MARK: - Channel Boost (時代再現)

    private nonisolated static func applyChannelBoost(_ image: CIImage, fx: PresetEffects) -> CIImage {
        guard abs(fx.redBoost - 1.0) > 0.001
            || abs(fx.greenBoost - 1.0) > 0.001
            || abs(fx.blueBoost - 1.0) > 0.001 else { return image }
        let f = CIFilter.colorMatrix()
        f.inputImage = image
        f.rVector = CIVector(x: CGFloat(fx.redBoost), y: 0, z: 0, w: 0)
        f.gVector = CIVector(x: 0, y: CGFloat(fx.greenBoost), z: 0, w: 0)
        f.bVector = CIVector(x: 0, y: 0, z: CGFloat(fx.blueBoost), w: 0)
        f.aVector = CIVector(x: 0, y: 0, z: 0, w: 1)
        return f.outputImage ?? image
    }

    // MARK: - Duotone (大正浪漫)

    private nonisolated static func applyDuotone(_ image: CIImage,
                                                  shadowHex: UInt32,
                                                  highlightHex: UInt32) -> CIImage {
        // ステップ1: モノクロ化（輝度ベース）
        let mono = CIFilter.colorControls()
        mono.inputImage = image
        mono.saturation = 0
        guard let gray = mono.outputImage else { return image }

        // ステップ2: 輝度を 2 色グラデーションへマッピング
        // false color はピクセルの明度を inputColor0(暗) と inputColor1(明) の間で線形補間する
        let s = colorFromHex(shadowHex)
        let h = colorFromHex(highlightHex)
        let f = CIFilter.falseColor()
        f.inputImage = gray
        f.color0 = s
        f.color1 = h
        return f.outputImage ?? image
    }

    private nonisolated static func colorFromHex(_ hex: UInt32) -> CIColor {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        return CIColor(red: r, green: g, blue: b)
    }

    // MARK: - Sharpen (CCD カメラ再現)

    private nonisolated static func applySharpen(_ image: CIImage, amount: Double) -> CIImage {
        let f = CIFilter.sharpenLuminance()
        f.inputImage = image
        f.sharpness = Float(amount * 1.4)
        f.radius = Float(1.0 + amount * 1.5)
        return f.outputImage ?? image
    }

    // MARK: - Bloom (ネオン・提灯)

    private nonisolated static func applyBloom(_ image: CIImage, amount: Double) -> CIImage {
        let f = CIFilter.bloom()
        f.inputImage = image
        f.intensity = Float(amount)
        f.radius = Float(8.0 + amount * 14.0)
        return f.outputImage?.cropped(to: image.extent) ?? image
    }

    // MARK: - Paper Texture (大正浪漫など)

    /// プログラム生成のファイバー風ノイズを overlay 合成。
    /// アセット同梱不要で、どの画素サイズでも自然に効く。
    private nonisolated static func applyPaperTexture(_ image: CIImage, amount: Double) -> CIImage {
        let random = CIFilter.randomGenerator()
        guard let raw = random.outputImage else { return image }

        // ノイズを縦方向に伸ばして繊維感を出す
        let stretched = raw.transformed(by: CGAffineTransform(scaleX: 1.2, y: 6.0))
        // 軽くぼかして粒立ちを抑える
        let blur = CIFilter.gaussianBlur()
        blur.inputImage = stretched
        blur.radius = 1.4
        let blurred = blur.outputImage?.cropped(to: image.extent) ?? stretched.cropped(to: image.extent)

        // セピア系に色付け
        let sepia = CIFilter.falseColor()
        sepia.inputImage = blurred
        sepia.color0 = CIColor(red: 0.55, green: 0.45, blue: 0.32)
        sepia.color1 = CIColor(red: 0.95, green: 0.88, blue: 0.74)
        guard let colored = sepia.outputImage else { return image }

        // overlay 合成（α で強さ調整）
        let mix = CIFilter.colorMatrix()
        mix.inputImage = colored
        mix.aVector = CIVector(x: 0, y: 0, z: 0, w: CGFloat(amount * 0.55))
        guard let masked = mix.outputImage else { return image }

        let blend = CIFilter.multiplyBlendMode()
        blend.inputImage = masked
        blend.backgroundImage = image
        return blend.outputImage?.cropped(to: image.extent) ?? image
    }

    // MARK: - Light Leak (昭和フィルム等)

    /// 画面右上から左下にかけてオレンジの漏れ光をスクリーン合成。
    /// フィルム端のリーク／オールドレンズのフレアを再現。
    private nonisolated static func applyLightLeak(_ image: CIImage, amount: Double) -> CIImage {
        let extent = image.extent
        let radius = max(extent.width, extent.height) * 0.95
        let center = CGPoint(x: extent.maxX - extent.width * 0.18,
                             y: extent.maxY - extent.height * 0.10)

        let gen = CIFilter.radialGradient()
        gen.center = center
        gen.radius0 = 0
        gen.radius1 = Float(radius)
        gen.color0 = CIColor(red: 1.0, green: 0.55, blue: 0.18,
                             alpha: CGFloat(min(1.0, amount * 1.4)))
        gen.color1 = CIColor(red: 1.0, green: 0.55, blue: 0.18, alpha: 0)
        guard let leak = gen.outputImage?.cropped(to: extent) else { return image }

        let blend = CIFilter.screenBlendMode()
        blend.inputImage = leak
        blend.backgroundImage = image
        return blend.outputImage?.cropped(to: extent) ?? image
    }

    // MARK: - Horizontal Jitter (VHS)

    private nonisolated static func applyHorizontalJitter(_ image: CIImage, amount: Double) -> CIImage {
        // displacement map にランダムノイズ（縦方向に伸ばし）を使い水平方向にズラす
        let rnd = CIFilter.randomGenerator()
        guard let raw = rnd.outputImage else { return image }
        let map = raw.transformed(by: CGAffineTransform(scaleX: 0.6, y: 22.0))
            .cropped(to: image.extent)
        let f = CIFilter.displacementDistortion()
        f.inputImage = image
        f.displacementImage = map
        f.scale = Float(amount * 6.0)
        return f.outputImage?.cropped(to: image.extent) ?? image
    }

    // MARK: - Blur / Glow

    private nonisolated static func applyBlur(_ image: CIImage, blur: BlurSetting) -> CIImage {
        var ci = image
        if blur.amount > 0.001 {
            let f = CIFilter.gaussianBlur()
            f.inputImage = ci
            f.radius = Float(blur.amount * 6.0)
            ci = f.outputImage?.cropped(to: image.extent) ?? ci
        }
        if blur.glow > 0.001 {
            let blurFilter = CIFilter.gaussianBlur()
            blurFilter.inputImage = ci
            blurFilter.radius = Float(blur.glow * 12.0)
            if let glowed = blurFilter.outputImage?.cropped(to: image.extent) {
                let blend = CIFilter.additionCompositing()
                let dimmer = CIFilter.colorMatrix()
                dimmer.inputImage = glowed
                let g = CGFloat(blur.glow * 0.35)
                dimmer.rVector = CIVector(x: g, y: 0, z: 0, w: 0)
                dimmer.gVector = CIVector(x: 0, y: g, z: 0, w: 0)
                dimmer.bVector = CIVector(x: 0, y: 0, z: g, w: 0)
                if let dim = dimmer.outputImage {
                    blend.inputImage = dim
                    blend.backgroundImage = ci
                    ci = blend.outputImage?.cropped(to: image.extent) ?? ci
                }
            }
        }
        return ci
    }

    // MARK: - Vignette

    /// 符号付きビネット。正値は通常の四隅暗、負値は中心を暗くする逆ビネット。
    private nonisolated static func applySignedVignette(_ image: CIImage, amount: Double) -> CIImage {
        if amount > 0 {
            let f = CIFilter.vignette()
            f.inputImage = image
            f.intensity = Float(amount * 1.2)
            f.radius = Float(1.5 + amount * 0.6)
            return f.outputImage ?? image
        }
        // 逆ビネット: 中心付近にグラデーション状の黒色をオーバーレイして中央を暗くする。
        let strength = -amount   // 0〜1
        let extent = image.extent
        let cx = extent.midX
        let cy = extent.midY
        let r0 = CGFloat(0)
        let r1 = min(extent.width, extent.height) * 0.6
        let alpha = CGFloat(min(1.0, strength * 0.7))

        let grad = CIFilter.radialGradient()
        grad.center = CGPoint(x: cx, y: cy)
        grad.radius0 = Float(r0)
        grad.radius1 = Float(r1)
        grad.color0 = CIColor(red: 0, green: 0, blue: 0, alpha: alpha)
        grad.color1 = CIColor(red: 0, green: 0, blue: 0, alpha: 0)
        guard let mask = grad.outputImage?.cropped(to: extent) else { return image }

        let composite = CIFilter.sourceOverCompositing()
        composite.inputImage = mask
        composite.backgroundImage = image
        return composite.outputImage?.cropped(to: extent) ?? image
    }

    // MARK: - VHS

    private nonisolated static func applyVHSFull(_ image: CIImage, vhs: VHSSetting) -> CIImage {
        var ci = image
        if vhs.colorShift > 0.001 || vhs.chromaticAberration > 0.001 {
            ci = applyChromaticAberration(ci, amount: max(vhs.colorShift, vhs.chromaticAberration))
        }
        if vhs.blurAmount > 0.001 {
            let f = CIFilter.gaussianBlur()
            f.inputImage = ci
            f.radius = Float(vhs.blurAmount * 3.0)
            ci = f.outputImage?.cropped(to: image.extent) ?? ci
        }
        if vhs.scanlineAmount > 0.001 {
            ci = applyScanlines(ci, amount: vhs.scanlineAmount)
        }
        return ci
    }

    private nonisolated static func applyChromaticAberration(_ image: CIImage, amount: Double) -> CIImage {
        let shift = CGFloat(amount * 4.0)
        let red = image.transformed(by: CGAffineTransform(translationX: shift, y: 0))
        let blue = image.transformed(by: CGAffineTransform(translationX: -shift, y: 0))

        let rOnly = CIFilter.colorMatrix()
        rOnly.inputImage = red
        rOnly.rVector = CIVector(x: 1, y: 0, z: 0, w: 0)
        rOnly.gVector = CIVector(x: 0, y: 0, z: 0, w: 0)
        rOnly.bVector = CIVector(x: 0, y: 0, z: 0, w: 0)

        let bOnly = CIFilter.colorMatrix()
        bOnly.inputImage = blue
        bOnly.rVector = CIVector(x: 0, y: 0, z: 0, w: 0)
        bOnly.gVector = CIVector(x: 0, y: 0, z: 0, w: 0)
        bOnly.bVector = CIVector(x: 0, y: 0, z: 1, w: 0)

        let gOnly = CIFilter.colorMatrix()
        gOnly.inputImage = image
        gOnly.rVector = CIVector(x: 0, y: 0, z: 0, w: 0)
        gOnly.gVector = CIVector(x: 0, y: 1, z: 0, w: 0)
        gOnly.bVector = CIVector(x: 0, y: 0, z: 0, w: 0)

        let add1 = CIFilter.additionCompositing()
        add1.inputImage = rOnly.outputImage
        add1.backgroundImage = gOnly.outputImage
        let add2 = CIFilter.additionCompositing()
        add2.inputImage = bOnly.outputImage
        add2.backgroundImage = add1.outputImage
        return add2.outputImage?.cropped(to: image.extent) ?? image
    }

    private nonisolated static func applyScanlines(_ image: CIImage, amount: Double) -> CIImage {
        let stripe = CIFilter.checkerboardGenerator()
        stripe.center = CGPoint(x: 0, y: 0)
        stripe.color0 = .black
        stripe.color1 = .clear
        stripe.width = 2
        stripe.sharpness = 0.5
        guard let pattern = stripe.outputImage?.cropped(to: image.extent) else { return image }

        let mix = CIFilter.colorMatrix()
        mix.inputImage = pattern
        let a = CGFloat(amount * 0.30)
        mix.aVector = CIVector(x: 0, y: 0, z: 0, w: a)
        guard let masked = mix.outputImage else { return image }

        let blend = CIFilter.sourceOverCompositing()
        blend.inputImage = masked
        blend.backgroundImage = image
        return blend.outputImage?.cropped(to: image.extent) ?? image
    }

    // MARK: - Grain

    private nonisolated static func applyGrain(_ image: CIImage, grain: GrainSetting) -> CIImage {
        let random = CIFilter.randomGenerator()
        guard let raw = random.outputImage else { return image }

        let dx = CGFloat(grain.seed % 1000)
        let dy = CGFloat((grain.seed / 1000) % 1000)
        let shifted = raw.transformed(by: CGAffineTransform(translationX: dx, y: dy))
            .cropped(to: image.extent)

        let downsampleScale = CGFloat(0.2 + grain.size * 0.8)
        let small = shifted.transformed(by: CGAffineTransform(scaleX: downsampleScale,
                                                              y: downsampleScale))
        let scaled = small.transformed(by: CGAffineTransform(scaleX: 1.0 / downsampleScale,
                                                             y: 1.0 / downsampleScale))
            .cropped(to: image.extent)

        var grainImage = scaled
        if grain.monochrome {
            let mono = CIFilter.colorMonochrome()
            mono.inputImage = grainImage
            mono.color = CIColor(red: 1, green: 1, blue: 1)
            mono.intensity = 1
            grainImage = mono.outputImage ?? grainImage
        }

        let mix = CIFilter.colorMatrix()
        mix.inputImage = grainImage
        let a = CGFloat(grain.amount * 0.45)
        mix.aVector = CIVector(x: 0, y: 0, z: 0, w: a)
        guard let masked = mix.outputImage else { return image }

        let blend = CIFilter.sourceOverCompositing()
        blend.inputImage = masked
        blend.backgroundImage = image
        return blend.outputImage?.cropped(to: image.extent) ?? image
    }
}
