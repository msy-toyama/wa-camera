//
//  AlbumView.swift
//  和カメラ - 撮影済み写真のアルバム (Phase 4)
//

import SwiftData
import SwiftUI

struct AlbumView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: [SortDescriptor(\AppPhoto.createdAt, order: .reverse)]) private var photos: [AppPhoto]
    @State private var selectedPhoto: AppPhoto?

    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2)
    ]

    var body: some View {
        ZStack {
            WaColor.shikkoku.ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                if photos.isEmpty {
                    emptyState
                } else {
                    grid
                }
            }
        }
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .fullScreenCover(item: $selectedPhoto) { photo in
            PhotoDetailView(photo: photo, repository: PhotoRepository(modelContext: modelContext)) {
                selectedPhoto = nil
            }
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(WaColor.washi)
                    .frame(width: 40, height: 40)
            }
            Spacer()
            Text("アルバム")
                .font(WaTypography.title(18))
                .tracking(6)
                .foregroundStyle(WaColor.washi)
            Spacer()
            Color.clear.frame(width: 40, height: 40)
        }
        .padding(.horizontal, WaSpacing.m)
        .padding(.vertical, WaSpacing.xs)
    }

    private var emptyState: some View {
        VStack(spacing: WaSpacing.m) {
            Spacer()
            Image(systemName: "photo.on.rectangle")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(WaColor.shu.opacity(0.7))
            Text("まだ写真がありません")
                .font(WaTypography.title(16))
                .foregroundStyle(WaColor.washi)
            Text("シャッターを切って\n最初の一枚を撮影しましょう")
                .multilineTextAlignment(.center)
                .font(WaTypography.body(13))
                .foregroundStyle(WaColor.kinari.opacity(0.7))
            Spacer()
        }
    }

    private var grid: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: WaSpacing.l, pinnedViews: []) {
                ForEach(groupedSections, id: \.id) { section in
                    VStack(alignment: .leading, spacing: WaSpacing.xs) {
                        Text(section.label)
                            .font(WaTypography.caption(11))
                            .tracking(3)
                            .foregroundStyle(WaColor.kinari.opacity(0.85))
                            .padding(.horizontal, WaSpacing.m)

                        LazyVGrid(columns: columns, spacing: 2) {
                            ForEach(section.photos) { photo in
                                Color.clear
                                    .aspectRatio(1, contentMode: .fit)
                                    .overlay(Thumbnail(photo: photo))
                                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        WaHaptics.selection()
                                        selectedPhoto = photo
                                    }
                            }
                        }
                        .padding(.horizontal, 2)
                    }
                }
            }
            .padding(.top, WaSpacing.s)
            .padding(.bottom, WaSpacing.l)
        }
        .safeAreaInset(edge: .bottom) {
            AdBannerView()
        }
    }

    /// 日付ごとにグループ化されたセクション。日付の新しい順。
    private var groupedSections: [DateSection] {
        let cal = Calendar.current
        let groups = Dictionary(grouping: photos) { cal.startOfDay(for: $0.createdAt) }
        let today = cal.startOfDay(for: Date())
        let yesterday = cal.date(byAdding: .day, value: -1, to: today) ?? today
        let formatterRecent: DateFormatter = {
            let f = DateFormatter()
            f.locale = Locale.current
            f.setLocalizedDateFormatFromTemplate("MMMd")
            return f
        }()
        let formatterFull: DateFormatter = {
            let f = DateFormatter()
            f.locale = Locale.current
            f.setLocalizedDateFormatFromTemplate("yyyyMMMd")
            return f
        }()
        return groups
            .map { (day, list) -> DateSection in
                let label: String
                if day == today {
                    label = String(localized: "今日")
                } else if day == yesterday {
                    label = String(localized: "昨日")
                } else if cal.isDate(day, equalTo: today, toGranularity: .year) {
                    label = formatterRecent.string(from: day)
                } else {
                    label = formatterFull.string(from: day)
                }
                let sorted = list.sorted { $0.createdAt > $1.createdAt }
                return DateSection(id: day, label: label, photos: sorted)
            }
            .sorted { $0.id > $1.id }
    }
}

private struct DateSection {
    let id: Date
    let label: String
    let photos: [AppPhoto]
}

private struct Thumbnail: View {
    let photo: AppPhoto
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Rectangle().fill(WaColor.sumi)
            }
            if photo.isFavorite {
                VStack {
                    HStack {
                        Spacer()
                        Image(systemName: "heart.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(WaColor.shu)
                            .padding(4)
                    }
                    Spacer()
                }
            }
        }
        // updatedAt を含めることで、上書き保存（再編集）後に確実に再読込される。
        .task(id: photo.updatedAt) {
            // バックグラウンドで読み込み
            let folder = photo.folderName
            let path = photo.thumbnailRelPath
            let img = await Task.detached(priority: .utility) {
                FileStorageService.loadImage(folderName: folder, fileName: path)
            }.value
            await MainActor.run { image = img }
        }
    }
}
