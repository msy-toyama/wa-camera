//
//  AppPhoto.swift
//  和カメラ - SwiftData モデル (Phase 4)
//
//  画像本体は Application Support/Photos/{id}/ 以下のファイルに保存し、
//  メタ情報のみ SwiftData に保持する（DB 軽量化）。
//

import Foundation
import SwiftData

@Model
final class AppPhoto {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var updatedAt: Date

    /// 適用したプリセット ID（PresetCatalog に存在するもの）
    var presetID: String

    /// 元のファイル名（端末ローカル）
    var folderName: String

    /// サムネイル（小） — Album 一覧で使う
    var thumbnailRelPath: String

    /// 編集後の画像（書き出し済み）
    var editedRelPath: String

    /// オリジナル（フィルタなし。再編集用）
    var originalRelPath: String

    /// メタ情報の JSON（ImageAdjustment / DateStampSetting / FrameSetting / ratio など）
    var metadataJSON: Data

    /// お気に入りフラグ
    var isFavorite: Bool

    init(id: UUID = UUID(),
         createdAt: Date = Date(),
         updatedAt: Date = Date(),
         presetID: String,
         folderName: String,
         thumbnailRelPath: String,
         editedRelPath: String,
         originalRelPath: String,
         metadataJSON: Data,
         isFavorite: Bool = false) {
        self.id = id
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.presetID = presetID
        self.folderName = folderName
        self.thumbnailRelPath = thumbnailRelPath
        self.editedRelPath = editedRelPath
        self.originalRelPath = originalRelPath
        self.metadataJSON = metadataJSON
        self.isFavorite = isFavorite
    }
}

/// SwiftData の metadataJSON フィールドにシリアライズする内容。
struct PhotoMetadata: Codable, Equatable, Sendable {
    var adjustment: ImageAdjustment
    var grain: GrainSetting
    var blur: BlurSetting
    var dateStamp: DateStampSetting
    var frame: FrameSetting
    var ratio: ExportRatio
}
