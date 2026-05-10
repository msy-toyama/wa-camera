//
//  PhotoLibraryService.swift
//  和カメラ - iPhone写真アプリへの保存
//

import Photos
import UIKit

enum PhotoLibraryError: Error {
    case notAuthorized
    case saveFailed(Error)
}

enum PhotoLibraryService {
    /// 編集済みの UIImage を写真アプリへ JPEG で保存する。
    static func save(_ image: UIImage) async throws {
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw PhotoLibraryError.notAuthorized
        }

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges {
                let request = PHAssetCreationRequest.forAsset()
                if let data = image.jpegData(compressionQuality: 0.95) {
                    let options = PHAssetResourceCreationOptions()
                    options.uniformTypeIdentifier = "public.jpeg"
                    request.addResource(with: .photo, data: data, options: options)
                }
            } completionHandler: { success, error in
                if success {
                    continuation.resume()
                } else if let error {
                    continuation.resume(throwing: PhotoLibraryError.saveFailed(error))
                } else {
                    continuation.resume(throwing: PhotoLibraryError.saveFailed(NSError(domain: "WaCamera", code: -1)))
                }
            }
        }
    }
}