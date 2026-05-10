//
//  PhotoDetailView.swift
//  和カメラ - アルバム詳細 (v1.4: 写真専用)
//

import SwiftUI
import UIKit

struct PhotoDetailView: View {
    let photo: AppPhoto
    let repository: PhotoRepository
    let onClose: () -> Void

    @State private var image: UIImage?
    @State private var originalImage: UIImage?
    @State private var permissions = PermissionManager()
    @State private var saveMessage: String?
    @State private var confirmDelete = false
    @State private var showsEdit = false

    var body: some View {
        ZStack {
            WaColor.shikkoku.ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                Spacer()
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .padding(WaSpacing.s)
                } else {
                    ProgressView().tint(WaColor.washi)
                }
                Spacer()
                bottomBar
            }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .alert("削除しますか？", isPresented: $confirmDelete) {
            Button("削除", role: .destructive) {
                repository.delete(photo)
                onClose()
            }
            Button("キャンセル", role: .cancel) {}
        } message: {
            Text("この写真は完全に削除されます。")
        }
        // updatedAt を id にすることで、再編集（上書き保存）から戻ってきた際に確実に再読込される。
        .task(id: photo.updatedAt) {
            let folder = photo.folderName
            let edited = photo.editedRelPath
            let original = photo.originalRelPath
            let img = await Task.detached(priority: .userInitiated) {
                FileStorageService.loadImage(folderName: folder, fileName: edited)
            }.value
            let orig = await Task.detached(priority: .utility) {
                FileStorageService.loadImage(folderName: folder, fileName: original)
            }.value
            await MainActor.run {
                image = img
                originalImage = orig
            }
        }
        .fullScreenCover(isPresented: $showsEdit) {
            if let originalImage {
                EditView(image: originalImage,
                         presetID: photo.presetID,
                         existingPhoto: photo) {
                    showsEdit = false
                }
            }
        }
    }

    private var topBar: some View {
        HStack {
            Button { onClose() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(WaColor.washi)
                    .frame(width: 40, height: 40)
            }
            Spacer()
            Button {
                WaHaptics.soft()
                repository.toggleFavorite(photo)
            } label: {
                Image(systemName: photo.isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: 16))
                    .foregroundStyle(photo.isFavorite ? WaColor.shu : WaColor.washi)
                    .frame(width: 40, height: 40)
            }
        }
        .padding(.horizontal, WaSpacing.m)
        .padding(.vertical, WaSpacing.xs)
    }

    private var bottomBar: some View {
        VStack(spacing: WaSpacing.s) {
            // 共有行（v1.2）：iOS 仕様により「特定 SNS のみを事前選択」できないため、
            // 純正シェアシートを 1 ボタンで開く UX に統合した。
            if let image {
                Button {
                    SocialShareService.fallbackShare(image, from: SocialShareService.topMostViewController())
                } label: {
                    HStack(spacing: WaSpacing.s) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 16, weight: .semibold))
                        Text("共有")
                            .font(WaTypography.bodyBold(14))
                    }
                    .foregroundStyle(WaColor.washi)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        Capsule().fill(WaColor.shu.opacity(0.85))
                    )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, WaSpacing.l)
            }

            HStack(spacing: WaSpacing.m) {
                Button(role: .destructive) {
                    confirmDelete = true
                } label: {
                    Image(systemName: "trash")
                        .frame(width: 48, height: 48)
                }
                .buttonStyle(WaCircleIconButtonStyle())

                Spacer()

                if originalImage != nil {
                    Button {
                        WaHaptics.selection()
                        showsEdit = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .frame(width: 48, height: 48)
                    }
                    .buttonStyle(WaCircleIconButtonStyle())
                }

                Button {
                    Task { await saveToPhotos() }
                } label: {
                    Image(systemName: "square.and.arrow.down")
                        .frame(width: 48, height: 48)
                }
                .buttonStyle(WaCircleIconButtonStyle())
            }
            .padding(.horizontal, WaSpacing.l)
        }
        .padding(.bottom, WaSpacing.l)
        .overlay(alignment: .top) {
            if let saveMessage {
                Text(saveMessage)
                    .font(WaTypography.caption(11))
                    .foregroundStyle(WaColor.washi)
                    .padding(.horizontal, WaSpacing.m)
                    .padding(.vertical, 6)
                    .background(WaColor.shu.opacity(0.85), in: Capsule())
                    .offset(y: -16)
            }
        }
    }

    private func saveToPhotos() async {
        if permissions.photoStatus == .unknown {
            _ = await permissions.requestPhotoLibraryAddOnly()
        }
        guard permissions.photoStatus == .authorized else {
            // v1.5: ローカライズされた文字列を String に展開して代入。
            saveMessage = String(localized: "写真ライブラリへのアクセスが必要です")
            return
        }
        guard let image else { return }
        do {
            try await PhotoLibraryService.save(image)
            saveMessage = String(localized: "保存しました")
            WaHaptics.success()
        } catch {
            saveMessage = error.localizedDescription
            WaHaptics.warning()
        }
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        saveMessage = nil
    }
}
