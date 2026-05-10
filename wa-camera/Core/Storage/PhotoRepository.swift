//
//  PhotoRepository.swift
//  和カメラ - SwiftData リポジトリ (Phase 4)
//

import Foundation
import SwiftData
import UIKit

@MainActor
final class PhotoRepository {
    let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    /// 撮影＆編集後の写真を保存する（ファイル + SwiftData レコード）。
    func save(original: UIImage,
              edited: UIImage,
              presetID: String,
              metadata: PhotoMetadata) throws -> AppPhoto {
        let thumb = FileStorageService.makeThumbnail(edited)
        let bundle = try FileStorageService.createPhotoBundle(original: original,
                                                              edited: edited,
                                                              thumbnail: thumb)
        let json = (try? JSONEncoder().encode(metadata)) ?? Data()
        let photo = AppPhoto(
            presetID: presetID,
            folderName: bundle.folderName,
            thumbnailRelPath: bundle.thumbnail,
            editedRelPath: bundle.edited,
            originalRelPath: bundle.original,
            metadataJSON: json
        )
        modelContext.insert(photo)
        try modelContext.save()
        return photo
    }

    func delete(_ photo: AppPhoto) {
        FileStorageService.deletePhotoBundle(folderName: photo.folderName)
        modelContext.delete(photo)
        try? modelContext.save()
    }

    /// 既存写真を上書き更新する（再編集用、v1.1）。
    /// 編集後画像・サムネイル・メタデータを差し替え updatedAt を更新する。
    /// 元画像（オリジナル）はそのまま残す（再編集の元データとして必須）。
    func update(_ photo: AppPhoto,
                edited: UIImage,
                presetID: String,
                metadata: PhotoMetadata) throws {
        let thumb = FileStorageService.makeThumbnail(edited)
        try FileStorageService.replaceEditedAndThumbnail(folderName: photo.folderName,
                                                         edited: edited,
                                                         thumbnail: thumb)
        photo.presetID = presetID
        photo.metadataJSON = (try? JSONEncoder().encode(metadata)) ?? Data()
        photo.updatedAt = Date()
        try modelContext.save()
    }

    func toggleFavorite(_ photo: AppPhoto) {
        photo.isFavorite.toggle()
        photo.updatedAt = Date()
        try? modelContext.save()
    }

    func loadEditedImage(for photo: AppPhoto) -> UIImage? {
        FileStorageService.loadImage(folderName: photo.folderName, fileName: photo.editedRelPath)
    }

    func loadThumbnail(for photo: AppPhoto) -> UIImage? {
        FileStorageService.loadImage(folderName: photo.folderName, fileName: photo.thumbnailRelPath)
    }
}
