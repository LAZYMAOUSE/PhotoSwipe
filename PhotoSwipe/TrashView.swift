import Photos
import SwiftUI

/// 待刪除清單（照片和影片）：可點一下救回，或一次真正刪除
struct TrashView: View {
    @EnvironmentObject private var library: PhotoLibraryManager
    @Environment(\.dismiss) private var dismiss
    @State private var isDeleting = false
    @State private var errorMessage: String?
    @State private var totalSize: Int64 = 0

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 4)]

    var body: some View {
        NavigationStack {
            Group {
                if library.trash.isEmpty {
                    ContentUnavailableView(
                        "沒有待刪除的項目",
                        systemImage: "trash.slash",
                        description: Text("左滑的照片和影片會先放在這裡，確認後才會真的刪除。")
                    )
                } else {
                    ScrollView {
                        Text("點一下可以救回來")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.top, 8)
                        LazyVGrid(columns: columns, spacing: 4) {
                            ForEach(library.trash, id: \.localIdentifier) { asset in
                                Button {
                                    withAnimation { library.restore(asset) }
                                } label: {
                                    AssetImageView(asset: asset)
                                        .aspectRatio(1, contentMode: .fit)
                                        .overlay(alignment: .bottomLeading) {
                                            if asset.isVideo {
                                                Label(asset.durationText, systemImage: "video.fill")
                                                    .font(.caption2.weight(.semibold).monospacedDigit())
                                                    .foregroundStyle(.white)
                                                    .padding(.horizontal, 5)
                                                    .padding(.vertical, 2)
                                                    .background(.black.opacity(0.5), in: Capsule())
                                                    .padding(4)
                                            }
                                        }
                                        .overlay(alignment: .bottomTrailing) {
                                            Image(systemName: "arrow.uturn.backward.circle.fill")
                                                .font(.title3)
                                                .foregroundStyle(.white, .black.opacity(0.4))
                                                .padding(4)
                                        }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(4)
                    }
                }
            }
            .navigationTitle("待刪除（\(library.trash.count)）")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("完成") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !library.trash.isEmpty { deleteBar }
            }
            .task(id: library.trash.map(\.localIdentifier)) {
                totalSize = library.trash.reduce(0) { $0 + $1.fileSize }
            }
            .alert("刪除失敗", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("好", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private var deleteBar: some View {
        VStack(spacing: 6) {
            Button(role: .destructive) {
                Task { await deleteAll() }
            } label: {
                Group {
                    if isDeleting {
                        ProgressView()
                    } else {
                        Text("刪除\(countText)").bold()
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .disabled(isDeleting)

            Text("可釋放約 \(totalSize.byteText)。會移到系統「最近刪除」，30 天內可以復原；要立刻釋放空間，請到「照片」App 的「最近刪除」清空。")
                .multilineTextAlignment(.center)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.bar)
    }

    /// 例如「 3 張照片、2 部影片」
    private var countText: String {
        let videos = library.trash.filter(\.isVideo).count
        let photos = library.trash.count - videos
        var parts: [String] = []
        if photos > 0 { parts.append(" \(photos) 張照片") }
        if videos > 0 { parts.append(" \(videos) 部影片") }
        return parts.joined(separator: "、")
    }

    private func deleteAll() async {
        isDeleting = true
        defer { isDeleting = false }
        do {
            try await library.emptyTrash()
        } catch let error as PHPhotosError where error.code == .userCancelled {
            // 使用者在系統確認視窗按了「不允許」，什麼都不做
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
