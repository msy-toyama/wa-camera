//
//  EditViewModel.swift
//  和カメラ - 編集画面の状態 (Phase 3)
//
//  - 元画像 (original) は不変
//  - プレビュー画像 (previewImage) は debounce 付きで再レンダリング
//  - exportFinalImage() で全工程をフル品質で適用した最終画像を返す
//

import Foundation
import SwiftUI
import UIKit

@MainActor
@Observable
final class EditViewModel {

    // MARK: - Public state
    let original: UIImage
    private(set) var previewImage: UIImage

    var presetID: String {
        didSet { scheduleRender() }
    }
    var adjustment: ImageAdjustment = .identity {
        didSet { scheduleRender() }
    }
    var grain: GrainSetting = .none {
        didSet { scheduleRender() }
    }
    var blur: BlurSetting = .none {
        didSet { scheduleRender() }
    }
    var dateStamp: DateStampSetting = .none {
        didSet { scheduleRender() }
    }
    var frame: FrameSetting = .none {
        didSet { scheduleRender() }
    }
    var ratio: ExportRatio = .original {
        didSet { scheduleRender() }
    }

    var isRendering: Bool = false

    /// v1.6 (P4-09): 編集開始時点の日時。`dateStamp.date == nil` のときに使う、
    /// プレビューと保存、スライダー操作中のフレーム間で同一の値を使うようにする。
    private let editStartDate: Date = Date()

    // MARK: - Internal
    /// プレビュー用に縮小したサンプル（高速）
    private let previewSource: UIImage
    private var renderTask: Task<Void, Never>?
    private var pendingRequestID: Int = 0

    // MARK: - Init
    init(original: UIImage, presetID: String = PresetCatalog.defaultPreset.id) {
        // v1.6 (P3-04): 超巨大画像による OOM を防ぐため 12M pixel 以上はダウンサンプル。
        self.original = Self.downsampledIfNeeded(original)
        self.previewImage = self.original
        self.presetID = presetID
        self.previewSource = Self.makePreviewSource(from: self.original)
        // 初回レンダー
        scheduleRender()
    }

    /// 既存写真を再編集するための初期化（v1.1）。
    /// metadataJSON から ImageAdjustment / GrainSetting / BlurSetting / DateStampSetting / FrameSetting / ExportRatio を復元する。
    init(existing photo: AppPhoto, original: UIImage) {
        let downsampled = Self.downsampledIfNeeded(original)
        self.original = downsampled
        self.previewImage = downsampled
        self.presetID = photo.presetID
        self.previewSource = Self.makePreviewSource(from: downsampled)
        do {
            let meta = try JSONDecoder().decode(PhotoMetadata.self, from: photo.metadataJSON)
            self.adjustment = meta.adjustment
            self.grain = meta.grain
            self.blur = meta.blur
            self.dateStamp = meta.dateStamp
            self.frame = meta.frame
            self.ratio = meta.ratio
        } catch {
            // v1.6 (P2-04): 以前は silent suppressだったがデコード失敗をログする。
            NSLog("[wa-camera] PhotoMetadata decode failed (using defaults): \(error)")
        }
        scheduleRender()
    }

    /// プレビュー用の小さい画像を作る（最大辺 1280px）
    private static func makePreviewSource(from image: UIImage) -> UIImage {
        let maxSide: CGFloat = 1280
        let size = image.size
        let scale = min(maxSide / max(size.width, size.height), 1.0)
        if scale >= 1.0 { return image }
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    /// v1.6 (P3-04): 画像が巨大 (より多くのピクセル) の場合、ダウンサンプルして OOM を回避する。
    /// しきい値 = 12M pixel (例: 4000x3000 や 4032x3024 ピクセル)。
    private static func downsampledIfNeeded(_ image: UIImage) -> UIImage {
        let maxPixels: CGFloat = 4000 * 3000
        let pixels = image.size.width * image.size.height
        guard pixels > maxPixels else { return image }
        let scale = sqrt(maxPixels / pixels)
        let newSize = CGSize(width: image.size.width * scale,
                             height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    // MARK: - Render

    /// 値変更時に呼ばれる。デバウンスで連続変更をまとめる。
    private func scheduleRender() {
        renderTask?.cancel()
        pendingRequestID &+= 1
        let id = pendingRequestID
        let preset = PresetCatalog.preset(for: presetID) ?? PresetCatalog.defaultPreset
        let input = FilterInput(preset: preset,
                                userAdjustment: adjustment,
                                userGrain: grain.amount > 0 ? grain : nil,
                                userBlur: (blur.amount > 0 || blur.glow > 0) ? blur : nil)
        let source = previewSource
        // v1.6 (P4-09): プレビューと保存で同一の日時を使うため、未設定なら editStartDate で埋めておく。
        var dateStamp = self.dateStamp
        if dateStamp.date == nil { dateStamp.date = editStartDate }
        let frame = frame
        let ratio = ratio

        isRendering = true
        renderTask = Task.detached(priority: .userInitiated) { [weak self] in
            // ~16ms debounce（プレビューのレスポンス向上 v1.1）
            try? await Task.sleep(nanoseconds: 16_000_000)
            if Task.isCancelled { return }
            let img = Self.renderPreviewPipeline(source: source,
                                                 input: input,
                                                 dateStamp: dateStamp,
                                                 frame: frame,
                                                 ratio: ratio)
            await MainActor.run { [weak self] in
                guard let self else { return }
                if id == self.pendingRequestID {
                    self.previewImage = img
                    self.isRendering = false
                }
            }
            _ = self
        }
    }

    /// プレビュー用パイプライン（書き出しと同一処理。v1.1 で統一）
    nonisolated private static func renderPreviewPipeline(source: UIImage,
                                              input: FilterInput,
                                              dateStamp: DateStampSetting,
                                              frame: FrameSetting,
                                              ratio: ExportRatio) -> UIImage {
        guard let cg = source.cgImage else { return source }
        let ci = CIImage(cgImage: cg)
        let filtered = FilterPipeline.apply(ci, input: input)
        guard var ui = ImageRenderer.makeUIImage(from: filtered,
                                                 scale: source.scale,
                                                 orientation: source.imageOrientation) else {
            return source
        }
        ui = CropRenderer.crop(ui, to: ratio)
        // v1.6 (P3-10): 順序を Frame → DateStamp に逆転。日付が常に最上部に表示され、
        // polaroid のキャプション帯の上にも乗るようになる。
        if frame.style != .none {
            ui = FrameRenderer.render(ui, setting: frame)
        }
        if dateStamp.style != .none {
            ui = DateStampRenderer.render(ui, setting: dateStamp)
        }
        return ui
    }

    // MARK: - Final export

    /// フル解像度・全フィルタ適用の最終画像を非同期で返す。
    func exportFinalImage() async -> UIImage {
        let preset = PresetCatalog.preset(for: presetID) ?? PresetCatalog.defaultPreset
        let input = FilterInput(preset: preset,
                                userAdjustment: adjustment,
                                userGrain: grain.amount > 0 ? grain : nil,
                                userBlur: (blur.amount > 0 || blur.glow > 0) ? blur : nil)
        let original = self.original
        var dateStamp = self.dateStamp
        // v1.6 (P4-09): 未設定なら editStartDate を使う。
        if dateStamp.date == nil { dateStamp.date = editStartDate }
        let frame = self.frame
        let ratio = self.ratio
        return await Task.detached(priority: .userInitiated) {
            var img = ImageRenderer.render(original, with: input)
            img = CropRenderer.crop(img, to: ratio)
            // v1.6 (P3-10): Frame → DateStamp の順。
            if frame.style != .none {
                img = FrameRenderer.render(img, setting: frame)
            }
            if dateStamp.style != .none {
                img = DateStampRenderer.render(img, setting: dateStamp)
            }
            return img
        }.value
    }
}
