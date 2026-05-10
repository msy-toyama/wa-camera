//
//  FileStorageService.swift
//  和カメラ - ローカルファイル保存 (Phase 4)
//
//  Application Support/Photos/{folderName}/
//      original.jpg
//      edited.jpg
//      thumbnail.jpg
//

import Foundation
import UIKit

enum FileStorageError: Error {
    case directoryUnavailable
    case writeFailed(String)
}

enum FileStorageService {

    nonisolated private static let photosFolderName = "Photos"

    /// 写真本体（original / edited / thumbnail）を保存するルート。
    /// Application Support 配下に置くことで、以下を保証する：
    ///   - アプリのアップデートや OS の再起動でデータが消えない
    ///   - ユーザーの「設定 > 一般 > iPhone ストレージ」から誤って消されない
    ///   - iCloud / iTunes バックアップ対象に含まれる（明示的に
    ///     `isExcludedFromBackup = false` を設定し、将来の SDK 仕様変更でも
    ///     ユーザーの大切な写真がバックアップから漏れない安全策とする）
    nonisolated static var photosRoot: URL? {
        guard let base = try? FileManager.default.url(for: .applicationSupportDirectory,
                                                      in: .userDomainMask,
                                                      appropriateFor: nil,
                                                      create: true) else { return nil }
        var url = base.appendingPathComponent(photosFolderName, isDirectory: true)
        if !FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        // バックアップ対象であることを明示（デフォルトと同じだが、誤設定への保険）。
        var values = URLResourceValues()
        values.isExcludedFromBackup = false
        try? url.setResourceValues(values)
        return url
    }

    /// 新しい写真フォルダを作って `(folderName, original, edited, thumbnail)` のパス情報を返す。
    nonisolated static func createPhotoBundle(original: UIImage,
                                              edited: UIImage,
                                              thumbnail: UIImage) throws -> (folderName: String,
                                                                            original: String,
                                                                            edited: String,
                                                                            thumbnail: String) {
        guard let root = photosRoot else { throw FileStorageError.directoryUnavailable }
        let folderName = UUID().uuidString
        let dir = root.appendingPathComponent(folderName, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        try writeJPEG(original, to: dir.appendingPathComponent("original.jpg"), quality: 0.95)
        try writeJPEG(edited, to: dir.appendingPathComponent("edited.jpg"), quality: 0.92)
        try writeJPEG(thumbnail, to: dir.appendingPathComponent("thumbnail.jpg"), quality: 0.7)

        return (folderName, "original.jpg", "edited.jpg", "thumbnail.jpg")
    }

    nonisolated static func loadImage(folderName: String, fileName: String) -> UIImage? {
        guard let root = photosRoot else { return nil }
        let url = root.appendingPathComponent(folderName, isDirectory: true)
            .appendingPathComponent(fileName)
        return UIImage(contentsOfFile: url.path)
    }

    nonisolated static func deletePhotoBundle(folderName: String) {
        guard let root = photosRoot else { return }
        let dir = root.appendingPathComponent(folderName, isDirectory: true)
        try? FileManager.default.removeItem(at: dir)
    }

    /// 既存写真の edited.jpg / thumbnail.jpg を上書きする（再編集時、v1.1）。
    nonisolated static func replaceEditedAndThumbnail(folderName: String,
                                                       edited: UIImage,
                                                       thumbnail: UIImage) throws {
        guard let root = photosRoot else { throw FileStorageError.directoryUnavailable }
        let dir = root.appendingPathComponent(folderName, isDirectory: true)
        try writeJPEG(edited, to: dir.appendingPathComponent("edited.jpg"), quality: 0.92)
        try writeJPEG(thumbnail, to: dir.appendingPathComponent("thumbnail.jpg"), quality: 0.7)
    }

    nonisolated static func makeThumbnail(_ image: UIImage, maxSide: CGFloat = 480) -> UIImage {
        let size = image.size
        let scale = min(maxSide / max(size.width, size.height), 1.0)
        if scale >= 1.0 { return image }
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let renderer = UIGraphicsImageRenderer(size: newSize, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    private nonisolated static func writeJPEG(_ image: UIImage, to url: URL, quality: CGFloat) throws {
        guard let data = image.jpegData(compressionQuality: quality) else {
            throw FileStorageError.writeFailed("JPEG エンコード失敗")
        }
        try data.write(to: url, options: .atomic)
    }
}
