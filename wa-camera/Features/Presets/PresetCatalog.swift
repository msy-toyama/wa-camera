//
//  PresetCatalog.swift
//  和カメラ - 全プリセット定義 v1.0 (30 種)
//
//  設計方針：
//  - Free 5 / Pro 25 = 30 種。Pro の価値を高く見せる比率。
//  - 各プリセットは「白いモヤだけ」を避け、最低 2 つ以上の固有特徴
//    （カラーシフト / トーンカーブ / 粒子 / ライトリーク / フリンジ等）を持つ。
//  - 平成デジカメは CCD 特性（ハイライトクリップ・緑被り・紫フリンジ）を再現。
//  - 昭和フィルムは Kodak Gold 系（温色・暗部茶色持ち上げ・大粒粒子・ライトリーク）。
//  - 各カテゴリ：時代文化 / フィルム機材 / 写真表現 / 夜景 / 四季 / 特殊。
//

import Foundation

enum PresetCatalog {
    nonisolated static let all: [CameraPreset] = [

        // ============================================================
        // MARK: Free（5 種）
        // ============================================================

        // 1. 令和クリア — モダン HDR 基準
        CameraPreset(
            id: "reiwa_clear",
            displayNameJa: "令和クリア",
            displayNameEn: "Reiwa Clear",
            category: .reiwa,
            isPro: false,
            adjustment: ImageAdjustment(
                exposure: 0.06, contrast: 0.10, highlights: -0.24, shadows: 0.14,
                saturation: 0.04, vibrance: 0.14, warmth: -0.04, fade: 0.02
            )
        ),

        // 2. 平成デジカメ — CCD 特性（ハイライトクリップ + 緑被り + 紫フリンジ + 低彩度）
        CameraPreset(
            id: "heisei_digicam",
            displayNameJa: "平成デジカメ",
            displayNameEn: "Heisei Digicam",
            category: .heisei,
            isPro: false,
            adjustment: ImageAdjustment(
                exposure: 0.06, contrast: 0.10, highlights: -0.18, shadows: 0.10,
                saturation: -0.08, vibrance: 0.05, warmth: -0.05, tint: 0.14,
                fade: 0.04, vignette: 0.02
            ),
            grain: GrainSetting(amount: 0.10, size: 0.30, roughness: 0.50),
            effects: PresetEffects(
                sharpen: 0.30,
                redBoost: 1.00, greenBoost: 1.04, blueBoost: 0.98,
                chromaticAberration: 0.35
            )
        ),

        // 3. 昭和フィルム — Kodak Gold 系（温色・ハイライトロールオフ・暗部茶色持ち上げ・大粒）
        CameraPreset(
            id: "showa_film",
            displayNameJa: "昭和フィルム",
            displayNameEn: "Showa Film",
            category: .showa,
            isPro: false,
            adjustment: ImageAdjustment(
                exposure: -0.02, contrast: 0.08, highlights: -0.18, shadows: 0.28,
                saturation: -0.08, warmth: 0.38, tint: -0.04, fade: 0.32, vignette: 0.32
            ),
            grain: GrainSetting(amount: 0.42, size: 0.75, roughness: 0.65),
            effects: PresetEffects(
                redBoost: 1.15, greenBoost: 0.96, blueBoost: 0.90,
                lightLeak: 0.18
            )
        ),

        // 4. 桜の春 — ピンクリフト + 柔らか光
        CameraPreset(
            id: "sakura_haru",
            displayNameJa: "桜の春",
            displayNameEn: "Sakura Spring",
            category: .reiwa,
            isPro: false,
            adjustment: ImageAdjustment(
                exposure: 0.12, contrast: -0.06, highlights: -0.12, shadows: 0.18,
                saturation: -0.05, vibrance: 0.10, warmth: 0.10, tint: 0.10,
                fade: 0.20
            ),
            blur: BlurSetting(amount: 0.02, glow: 0.22),
            effects: PresetEffects(redBoost: 1.06, greenBoost: 0.99, blueBoost: 1.02)
        ),

        // 5. 墨絵モノクロ — 純黒白 + 紙テクスチャ
        CameraPreset(
            id: "monochrome_sumi",
            displayNameJa: "墨絵モノクロ",
            displayNameEn: "Sumi Monochrome",
            category: .reiwa,
            isPro: false,
            adjustment: ImageAdjustment(
                exposure: 0.00, contrast: 0.28, highlights: -0.10, shadows: 0.10,
                saturation: -1.00, fade: 0.06, vignette: 0.18
            ),
            grain: GrainSetting(amount: 0.18, size: 0.5, roughness: 0.6, monochrome: true),
            effects: PresetEffects(paperTexture: 0.22)
        ),

        // ============================================================
        // MARK: Pro — 時代文化（5 種）
        // ============================================================

        // 6. 大正浪漫 — セピアデュオトーン + 紙質感
        CameraPreset(
            id: "taisho_roman",
            displayNameJa: "大正浪漫",
            displayNameEn: "Taisho Roman",
            category: .taisho,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: -0.08, contrast: -0.12, saturation: -0.95,
                warmth: 0.20, fade: 0.42, vignette: 0.34
            ),
            grain: GrainSetting(amount: 0.38, size: 0.6, roughness: 0.5),
            effects: PresetEffects(
                duotoneEnabled: true,
                duotoneShadowHex: 0x1A0E08,
                duotoneHighlightHex: 0xD8B872,
                paperTexture: 0.32
            )
        ),

        // 7. 明治ハイカラ — シアノタイプ青 + 古紙
        CameraPreset(
            id: "meiji_haikara",
            displayNameJa: "明治ハイカラ",
            displayNameEn: "Meiji Cyanotype",
            category: .taisho,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: -0.06, contrast: -0.05, saturation: -1.00,
                fade: 0.28, vignette: 0.28
            ),
            grain: GrainSetting(amount: 0.28, size: 0.55, roughness: 0.5),
            effects: PresetEffects(
                duotoneEnabled: true,
                duotoneShadowHex: 0x0A1A38,
                duotoneHighlightHex: 0xC8D8E8,
                paperTexture: 0.30
            )
        ),

        // 8. 昭和喫茶 — 暖色低照度 + 木目色温
        CameraPreset(
            id: "showa_kissaten",
            displayNameJa: "昭和喫茶",
            displayNameEn: "Showa Cafe",
            category: .showa,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: -0.12, contrast: 0.10, highlights: -0.22, shadows: 0.10,
                saturation: -0.18, warmth: 0.45, tint: -0.04, fade: 0.20, vignette: 0.30
            ),
            grain: GrainSetting(amount: 0.30, size: 0.60, roughness: 0.55),
            effects: PresetEffects(
                redBoost: 1.10, greenBoost: 0.94, blueBoost: 0.82,
                lightLeak: 0.10
            )
        ),

        // 9. 平成プリクラ — ハイキー過彩度ピンク
        // Ref: 1990s 末〜2000s 初頭のプリント倶楽部機。露出大幅+、肌色マゼンタ寄り、
        // 強いグロー / ブルームでスムージング、シャドウも持ち上がってフラットになる。
        CameraPreset(
            id: "heisei_purikura",
            displayNameJa: "平成プリクラ",
            displayNameEn: "Heisei Purikura",
            category: .heisei,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.34, contrast: -0.14, highlights: 0.22, shadows: 0.34,
                saturation: 0.20, vibrance: 0.32, warmth: 0.12, tint: 0.22,
                fade: 0.16
            ),
            blur: BlurSetting(glow: 0.30),
            effects: PresetEffects(
                bloom: 0.28,
                redBoost: 1.10, greenBoost: 0.98, blueBoost: 1.04
            )
        ),

        // 10. 茶室わび — 暗茶低照度 + 畳粒子
        CameraPreset(
            id: "chashitsu_wabi",
            displayNameJa: "茶室わび",
            displayNameEn: "Chashitsu Wabi",
            category: .taisho,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: -0.18, contrast: 0.06, highlights: -0.32, shadows: -0.10,
                saturation: -0.30, warmth: 0.28, fade: 0.22, vignette: 0.42
            ),
            grain: GrainSetting(amount: 0.22, size: 0.65, roughness: 0.55),
            effects: PresetEffects(
                paperTexture: 0.20,
                redBoost: 1.04, greenBoost: 0.94, blueBoost: 0.84
            )
        ),

        // ============================================================
        // MARK: Pro — フィルム機材（6 種）
        // ============================================================

        // 11. コダックゴールド 200 — 暖色定番
        // Ref: Kodak Gold 200（C-41）。日中ネガの基準色。やや黄寄りの肌色、
        // ハイライトでオレンジが伸び、暗部は茶色持ち上げ。粒子は ISO200 相当の細粒。
        CameraPreset(
            id: "kodak_gold_200",
            displayNameJa: "コダックゴールド",
            displayNameEn: "Kodak Gold 200",
            category: .film,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.04, contrast: 0.06, highlights: -0.12, shadows: 0.20,
                saturation: 0.04, vibrance: 0.06, warmth: 0.22, tint: -0.02,
                fade: 0.16, vignette: 0.18
            ),
            grain: GrainSetting(amount: 0.26, size: 0.55, roughness: 0.50),
            effects: PresetEffects(redBoost: 1.08, greenBoost: 0.99, blueBoost: 0.93)
        ),

        // 12. フジスペリア 400 — 緑寄り爽やか
        // Ref: Fujicolor Superia 400。第 4 色層 (4th cyan) 由来の緑被りが特徴。
        // ハイライトはやや青寄り、シャドウはマゼンタに転ぶ split-tone 風挙動。
        CameraPreset(
            id: "fuji_superia_400",
            displayNameJa: "フジスペリア",
            displayNameEn: "Fuji Superia 400",
            category: .film,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.04, contrast: 0.12, highlights: -0.10, shadows: 0.10,
                saturation: 0.10, vibrance: 0.12, warmth: -0.10, tint: -0.08,
                fade: 0.08, vignette: 0.14
            ),
            grain: GrainSetting(amount: 0.32, size: 0.60, roughness: 0.55),
            effects: PresetEffects(redBoost: 0.98, greenBoost: 1.08, blueBoost: 1.02)
        ),

        // 13. ベルビア 50 — 高彩度風景フィルム
        // Ref: Fujichrome Velvia 50（リバーサル）。世界一彩度が高いとされる風景用。
        // 深い青空・濃い緑、ハイライトはぎりぎりまで耐える。粒子は極めて細かい。
        CameraPreset(
            id: "velvia_50",
            displayNameJa: "ベルビア50",
            displayNameEn: "Velvia 50",
            category: .film,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: -0.04, contrast: 0.22, highlights: -0.20, shadows: -0.06,
                saturation: 0.34, vibrance: 0.22, warmth: 0.00, fade: 0.02, vignette: 0.18
            ),
            grain: GrainSetting(amount: 0.08, size: 0.35, roughness: 0.40),
            effects: PresetEffects(redBoost: 1.08, greenBoost: 1.06, blueBoost: 1.02)
        ),

        // 14. ポートラ 400 — 肌色専用ローコントラスト
        // Ref: Kodak Portra 400。ポートレート定番。低コントラスト、抑制的な彩度、
        // 肌色はわずかに温かく整い、ハイライトのロールオフが滑らか。粒子は中庸。
        CameraPreset(
            id: "portra_400",
            displayNameJa: "ポートラ400",
            displayNameEn: "Portra 400",
            category: .film,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.06, contrast: -0.12, highlights: -0.22, shadows: 0.24,
                saturation: -0.08, vibrance: 0.04, warmth: 0.10, tint: 0.04,
                fade: 0.16, vignette: 0.10
            ),
            grain: GrainSetting(amount: 0.18, size: 0.45, roughness: 0.45),
            effects: PresetEffects(redBoost: 1.04, greenBoost: 1.00, blueBoost: 0.96)
        ),

        // 15. イルフォード HP5 — クラシック B&W
        CameraPreset(
            id: "ilford_hp5",
            displayNameJa: "イルフォードHP5",
            displayNameEn: "Ilford HP5",
            category: .film,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.00, contrast: 0.18, highlights: -0.10, shadows: 0.06,
                saturation: -1.00, fade: 0.08, vignette: 0.22
            ),
            grain: GrainSetting(amount: 0.36, size: 0.65, roughness: 0.55, monochrome: true),
            effects: PresetEffects()
        ),

        // 16. ポラロイド SX-70 — スクエア + 退色
        // Ref: Polaroid SX-70 (1972 オリジナル発色)。インテグラル方式特有の
        // 緑・マゼンタへの色転び、低コントラスト、強いマット感、ライトリーク跡。
        CameraPreset(
            id: "polaroid_sx70",
            displayNameJa: "ポラロイド",
            displayNameEn: "Polaroid SX-70",
            category: .film,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.06, contrast: -0.10, highlights: -0.08, shadows: 0.20,
                saturation: -0.14, warmth: 0.10, tint: 0.10, fade: 0.32, vignette: 0.22
            ),
            grain: GrainSetting(amount: 0.16, size: 0.55, roughness: 0.50),
            effects: PresetEffects(
                redBoost: 1.04, greenBoost: 0.98, blueBoost: 0.94,
                lightLeak: 0.12
            )
        ),

        // ============================================================
        // MARK: Pro — 写真表現（4 種）
        // ============================================================

        // 17. 森山大道 — 高コントラスト粗粒モノクロ
        CameraPreset(
            id: "daido_moriyama",
            displayNameJa: "森山大道",
            displayNameEn: "Daido Moriyama",
            category: .film,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: -0.06, contrast: 0.55, highlights: -0.30, shadows: -0.30,
                saturation: -1.00, fade: 0.04, vignette: 0.30
            ),
            grain: GrainSetting(amount: 0.55, size: 0.85, roughness: 0.85, monochrome: true),
            effects: PresetEffects()
        ),

        // 18. ロモ・クロスプロセス — シアンシャドウ + 黄ハイライト
        // Ref: ポジフィルム (E-6) を C-41 で現像する Cross Process。
        // 高コントラスト、ハイライト黄〜緑、シャドウ シアン〜青、強い vignette。
        CameraPreset(
            id: "lomo_xpro",
            displayNameJa: "ロモXP",
            displayNameEn: "Lomo X-Pro",
            category: .film,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.02, contrast: 0.36, highlights: -0.14, shadows: -0.24,
                saturation: 0.24, vibrance: 0.18, warmth: -0.10, tint: -0.10,
                fade: 0.08, vignette: 0.44
            ),
            grain: GrainSetting(amount: 0.20, size: 0.50, roughness: 0.50),
            effects: PresetEffects(redBoost: 1.04, greenBoost: 1.08, blueBoost: 0.92)
        ),

        // 19. ピクトリアル — ソフトフォーカス絵画調
        CameraPreset(
            id: "pictorial_soft",
            displayNameJa: "ピクトリアル",
            displayNameEn: "Pictorial Soft",
            category: .taisho,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.06, contrast: -0.12, highlights: -0.10, shadows: 0.22,
                saturation: -0.20, warmth: 0.18, fade: 0.28, vignette: 0.32
            ),
            grain: GrainSetting(amount: 0.18, size: 0.50, roughness: 0.45),
            blur: BlurSetting(amount: 0.06, glow: 0.40),
            effects: PresetEffects(paperTexture: 0.20)
        ),

        // 20. 青写真 — 青単色プリント
        CameraPreset(
            id: "cyanotype_aozora",
            displayNameJa: "青写真",
            displayNameEn: "Cyanotype",
            category: .taisho,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.00, contrast: 0.10, saturation: -1.00, fade: 0.20, vignette: 0.20
            ),
            grain: GrainSetting(amount: 0.18, size: 0.55, roughness: 0.50),
            effects: PresetEffects(
                duotoneEnabled: true,
                duotoneShadowHex: 0x081E3A,
                duotoneHighlightHex: 0xCDE2EE
            )
        ),

        // ============================================================
        // MARK: Pro — 夜景・都市（3 種）
        // ============================================================

        // 21. 東京夜景 — ティールオレンジ
        CameraPreset(
            id: "tokyo_night",
            displayNameJa: "東京夜景",
            displayNameEn: "Tokyo Night",
            category: .reiwa,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.02, contrast: 0.32, highlights: -0.32, shadows: -0.40,
                saturation: 0.18, vibrance: 0.22, warmth: -0.06, tint: -0.04,
                vignette: 0.45
            ),
            effects: PresetEffects(
                bloom: 0.42,
                redBoost: 1.06, greenBoost: 0.96, blueBoost: 1.04
            )
        ),

        // 22. 渋谷ネオン — マゼンタ＋シアン爽快
        CameraPreset(
            id: "shibuya_neon",
            displayNameJa: "渋谷ネオン",
            displayNameEn: "Shibuya Neon",
            category: .reiwa,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.04, contrast: 0.28, highlights: -0.20, shadows: -0.32,
                saturation: 0.28, vibrance: 0.22, warmth: -0.12, tint: 0.20,
                vignette: 0.35
            ),
            effects: PresetEffects(
                bloom: 0.50,
                redBoost: 1.12, greenBoost: 0.92, blueBoost: 1.10
            )
        ),

        // 23. 歌舞伎町 — 強赤ネオン + 黒沈み
        CameraPreset(
            id: "shinjuku_kabukicho",
            displayNameJa: "歌舞伎町",
            displayNameEn: "Kabukicho Red",
            category: .reiwa,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: -0.04, contrast: 0.40, highlights: -0.30, shadows: -0.50,
                saturation: 0.30, vibrance: 0.18, warmth: 0.22, tint: -0.04,
                vignette: 0.50
            ),
            effects: PresetEffects(
                bloom: 0.55,
                redBoost: 1.20, greenBoost: 0.86, blueBoost: 0.92
            )
        ),

        // ============================================================
        // MARK: Pro — 日本の四季（5 種）
        // ============================================================

        // 24. 梅雨雨 — 青灰くすみ
        CameraPreset(
            id: "tsuyu_ame",
            displayNameJa: "梅雨雨",
            displayNameEn: "Rainy Tsuyu",
            category: .reiwa,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: -0.06, contrast: -0.04, highlights: -0.18, shadows: 0.18,
                saturation: -0.32, warmth: -0.18, tint: -0.08,
                fade: 0.22, vignette: 0.20
            ),
            grain: GrainSetting(amount: 0.10, size: 0.45, roughness: 0.40),
            effects: PresetEffects(redBoost: 0.92, greenBoost: 0.98, blueBoost: 1.06)
        ),

        // 25. 夏空 — ビビッド青空
        CameraPreset(
            id: "natsuzora",
            displayNameJa: "夏空",
            displayNameEn: "Summer Sky",
            category: .reiwa,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.10, contrast: 0.18, highlights: -0.18, shadows: 0.04,
                saturation: 0.20, vibrance: 0.22, warmth: -0.06, tint: -0.04,
                vignette: 0.10
            ),
            effects: PresetEffects(redBoost: 1.02, greenBoost: 1.04, blueBoost: 1.10)
        ),

        // 26. 夏祭ナイト — 暖色ぼんやり灯り
        CameraPreset(
            id: "matsuri_night",
            displayNameJa: "夏祭ナイト",
            displayNameEn: "Matsuri Night",
            category: .showa,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: -0.02, contrast: 0.18, highlights: -0.22, shadows: -0.14,
                saturation: 0.30, vibrance: 0.18, warmth: 0.48, vignette: 0.32
            ),
            grain: GrainSetting(amount: 0.14, size: 0.40, roughness: 0.45),
            effects: PresetEffects(
                bloom: 0.40,
                redBoost: 1.10, greenBoost: 0.96, blueBoost: 0.92
            )
        ),

        // 27. 紅葉秋 — 赤橙 + 落葉色
        CameraPreset(
            id: "kouyou_aki",
            displayNameJa: "紅葉秋",
            displayNameEn: "Autumn Leaves",
            category: .reiwa,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.02, contrast: 0.16, highlights: -0.18, shadows: 0.10,
                saturation: 0.18, vibrance: 0.18, warmth: 0.30, tint: -0.04,
                fade: 0.10, vignette: 0.22
            ),
            grain: GrainSetting(amount: 0.18, size: 0.55, roughness: 0.50),
            effects: PresetEffects(redBoost: 1.14, greenBoost: 1.00, blueBoost: 0.86)
        ),

        // 28. 雪国 — 寒色フェード
        CameraPreset(
            id: "snow_country",
            displayNameJa: "雪国",
            displayNameEn: "Snow Country",
            category: .reiwa,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.20, contrast: -0.04, highlights: 0.12, shadows: 0.06,
                saturation: -0.55, warmth: -0.32, tint: 0.06, fade: 0.30
            ),
            grain: GrainSetting(amount: 0.22, size: 0.50, roughness: 0.50),
            effects: PresetEffects(redBoost: 0.95, greenBoost: 0.98, blueBoost: 1.08)
        ),

        // ============================================================
        // MARK: Pro — 特殊（2 種）
        // ============================================================

        // 29. 京都ソフト — 柔ら光
        CameraPreset(
            id: "kyoto_soft",
            displayNameJa: "京都ソフト",
            displayNameEn: "Kyoto Soft",
            category: .reiwa,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.10, contrast: -0.10, highlights: -0.14, shadows: 0.18,
                saturation: -0.06, warmth: 0.04, tint: -0.10, fade: 0.20
            ),
            blur: BlurSetting(amount: 0.04, glow: 0.32),
            effects: PresetEffects(redBoost: 0.98, greenBoost: 1.04, blueBoost: 1.00)
        ),

        // 30. VHS 旅 — VHS 再生風
        CameraPreset(
            id: "vhs_trip",
            displayNameJa: "VHS旅",
            displayNameEn: "VHS Trip",
            category: .vhs,
            isPro: true,
            adjustment: ImageAdjustment(
                exposure: 0.02, contrast: 0.10, highlights: 0.10, shadows: 0.04,
                saturation: 0.32, warmth: 0.12, fade: 0.18, vignette: 0.18
            ),
            grain: GrainSetting(amount: 0.30, size: 0.75, roughness: 0.75),
            blur: BlurSetting(amount: 0.08),
            vhs: VHSSetting(noiseAmount: 0.5, colorShift: 0.65, scanlineAmount: 0.55,
                            blurAmount: 0.18, chromaticAberration: 0.55,
                            dateOverlayEnabled: true),
            effects: PresetEffects(horizontalJitter: 0.4)
        ),
    ]

    nonisolated static func preset(for id: String) -> CameraPreset? {
        all.first { $0.id == id }
    }

    /// 既定プリセット（起動時に選択）。
    nonisolated static var defaultPreset: CameraPreset { all[0] }
}
