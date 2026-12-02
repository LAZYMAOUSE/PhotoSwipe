import Photos
import SwiftUI

/// 待刪除清單：可點照片救回，或一次真正刪除
struct TrashView: View {
    @EnvironmentObject private var library: PhotoLibraryManager
    @Environment(\.dismiss) private var dismiss
    @State private var isDeleting = false
    @State private var errorMessage: String?

    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 4)]

    var body: some View {
        NavigationStack {
            Group {
                if library.trash.isEmpty {
                    ContentUnavailableView(
                        "沒有待刪除的照片",
                        systemImage: "trash.slash",
                        description: Text("左滑的照片會先放在這裡，確認後才會真的刪除。")
                    )
                } else {
                    ScrollView {
                        Text("點一下照片可以救回來")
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
                        Text("刪除 \(library.trash.count) 張照片").bold()
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .disabled(isDeleting)

            Text("照片會移到系統「最近刪除」，30 天內可以復原。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.bar)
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
