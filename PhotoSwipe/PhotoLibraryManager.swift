import Photos
import SwiftUI

enum SwipeDecision {
    case keep
    case delete
}

/// 整理模式：照片或影片
enum MediaMode: String, CaseIterable, Identifiable {
    case photo
    case video

    var id: String { rawValue }
    var title: String { self == .photo ? "照片" : "影片" }
    var unit: String { self == .photo ? "張" : "部" }
    var mediaType: PHAssetMediaType { self == .photo ? .image : .video }
}

/// 待整理清單中的一個項目。每次放進清單（包含「復原」）都會拿到新的 id，
/// 讓畫面一定建立全新的卡片，不會沿用飛出去那張卡片的舊狀態。
struct QueueItem: Identifiable {
    let id = UUID()
    let asset: PHAsset
}

struct HistoryEntry {
    let asset: PHAsset
    let decision: SwipeDecision
}

/// 負責相簿權限、讀取照片 / 影片、記錄「保留 / 待刪除」與實際刪除。
@MainActor
final class PhotoLibraryManager: ObservableObject {
    @Published private(set) var authorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    /// 目前模式中還沒滑過的項目（第一個就是畫面最上面那張卡片）
    @Published private(set) var queue: [QueueItem] = []
    /// 左滑後暫存、尚未真正刪除的項目（照片和影片共用一個清單）
    @Published private(set) var trash: [PHAsset] = []
    /// 本次操作紀錄，用來「復原」
    @Published private(set) var history: [HistoryEntry] = []
    @Published private(set) var isLoading = false
    @Published private(set) var keptCount = 0
    @Published var newestFirst: Bool {
        didSet {
            UserDefaults.standard.set(newestFirst, forKey: Keys.newestFirst)
            loadAssets()
        }
    }
    @Published var mode: MediaMode {
        didSet {
            guard mode != oldValue else { return }
            UserDefaults.standard.set(mode.rawValue, forKey: Keys.mode)
            loadAssets()
        }
    }

    private var keptIDs: Set<String>
    private var trashIDs: [String]

    private enum Keys {
        static let kept = "keptIDs"
        static let trash = "trashIDs"
        static let newestFirst = "newestFirst"
        static let mode = "mediaMode"
    }

    init() {
        let defaults = UserDefaults.standard
        keptIDs = Set(defaults.stringArray(forKey: Keys.kept) ?? [])
        trashIDs = defaults.stringArray(forKey: Keys.trash) ?? []
        newestFirst = defaults.object(forKey: Keys.newestFirst) as? Bool ?? true
        mode = MediaMode(rawValue: defaults.string(forKey: Keys.mode) ?? "") ?? .photo
        keptCount = keptIDs.count
        if hasAccess { loadAssets() }
    }

    var hasAccess: Bool {
        authorizationStatus == .authorized || authorizationStatus == .limited
    }

    // MARK: - 權限

    func requestAccess() async {
        authorizationStatus = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        if hasAccess { loadAssets() }
    }

    /// 從「設定」回到 App 時重新檢查權限
    func refreshAuthorization() {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        guard status != authorizationStatus else { return }
        authorizationStatus = status
        if hasAccess { loadAssets() }
    }

    // MARK: - 讀取

    func loadAssets() {
        isLoading = true

        // 待刪除清單：照片和影片都要，所以用 ID 直接抓
        var trashed: [String: PHAsset] = [:]
        if !trashIDs.isEmpty {
            PHAsset.fetchAssets(withLocalIdentifiers: trashIDs, options: nil)
                .enumerateObjects { asset, _, _ in trashed[asset.localIdentifier] = asset }
        }
        trash = trashIDs.compactMap { trashed[$0] }   // 已經不存在的會自動被清掉

        // 目前模式的待整理清單
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: !newestFirst)]
        let result = PHAsset.fetchAssets(with: mode.mediaType, options: options)

        let kept = keptIDs
        let trashSet = Set(trashIDs)
        var pending: [PHAsset] = []
        result.enumerateObjects { asset, _, _ in
            let id = asset.localIdentifier
            if !trashSet.contains(id) && !kept.contains(id) {
                pending.append(asset)
            }
        }

        queue = pending.map { QueueItem(asset: $0) }
        history = []
        save()
        isLoading = false
    }

    // MARK: - 滑動決定

    func decide(_ asset: PHAsset, _ decision: SwipeDecision) {
        guard let index = queue.firstIndex(where: { $0.asset.localIdentifier == asset.localIdentifier }) else { return }
        queue.remove(at: index)
        switch decision {
        case .keep: keptIDs.insert(asset.localIdentifier)
        case .delete: trash.append(asset)
        }
        history.append(HistoryEntry(asset: asset, decision: decision))
        save()
    }

    func undo() {
        guard let last = history.popLast() else { return }
        let id = last.asset.localIdentifier
        switch last.decision {
        case .keep: keptIDs.remove(id)
        case .delete: trash.removeAll { $0.localIdentifier == id }
        }
        queue.removeAll { $0.asset.localIdentifier == id }   // 保險：避免重複
        queue.insert(QueueItem(asset: last.asset), at: 0)
        save()
    }

    /// 從待刪除清單救回一個項目；如果是目前模式的類型，放回卡片最上面
    func restore(_ asset: PHAsset) {
        let id = asset.localIdentifier
        trash.removeAll { $0.localIdentifier == id }
        history.removeAll { $0.asset.localIdentifier == id }
        if asset.mediaType == mode.mediaType {
            queue.removeAll { $0.asset.localIdentifier == id }
            queue.insert(QueueItem(asset: asset), at: 0)
        }
        save()
    }

    /// 真正刪除。iOS 會跳出系統確認視窗，項目會移到「最近刪除」（30 天內可復原）。
    @discardableResult
    func emptyTrash() async throws -> Int {
        let ids = trash.map(\.localIdentifier)
        guard !ids.isEmpty else { return 0 }

        try await PHPhotoLibrary.shared().performChanges { @Sendable in
            let assets = PHAsset.fetchAssets(withLocalIdentifiers: ids, options: nil)
            PHAssetChangeRequest.deleteAssets(assets)
        }

        let deleted = Set(ids)
        trash.removeAll { deleted.contains($0.localIdentifier) }
        history.removeAll { deleted.contains($0.asset.localIdentifier) }
        save()
        return ids.count
    }

    /// 清除「已保留」紀錄，讓所有項目重新出現（待刪除清單不受影響）
    func resetKept() {
        keptIDs = []
        save()
        loadAssets()
    }

    // MARK: - 儲存進度

    private func save() {
        trashIDs = trash.map(\.localIdentifier)
        let defaults = UserDefaults.standard
        defaults.set(Array(keptIDs), forKey: Keys.kept)
        defaults.set(trashIDs, forKey: Keys.trash)
        keptCount = keptIDs.count
    }
}

// MARK: - 影片資訊

extension PHAsset {
    var isVideo: Bool { mediaType == .video }

    /// 影片長度，例如 1:05、1:02:03
    var durationText: String {
        let total = Int(duration.rounded())
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }

    /// 檔案大小（位元組）。iCloud 上還沒下載的項目也查得到。
    var fileSize: Int64 {
        PHAssetResource.assetResources(for: self)
            .compactMap { ($0.value(forKey: "fileSize") as? NSNumber)?.int64Value }
            .max() ?? 0
    }
}

extension Int64 {
    var byteText: String {
        ByteCountFormatter.string(fromByteCount: self, countStyle: .file)
    }
}
