import Photos
import SwiftUI

enum SwipeDecision {
    case keep
    case delete
}

struct HistoryEntry {
    let asset: PHAsset
    let decision: SwipeDecision
}

/// 負責相簿權限、讀取照片、記錄「保留 / 待刪除」與實際刪除。
@MainActor
final class PhotoLibraryManager: ObservableObject {
    @Published private(set) var authorizationStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    /// 還沒滑過的照片（第一張就是畫面最上面那張卡片）
    @Published private(set) var queue: [PHAsset] = []
    /// 左滑後暫存、尚未真正刪除的照片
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

    private var keptIDs: Set<String>
    private var trashIDs: [String]

    private enum Keys {
        static let kept = "keptIDs"
        static let trash = "trashIDs"
        static let newestFirst = "newestFirst"
    }

    init() {
        let defaults = UserDefaults.standard
        keptIDs = Set(defaults.stringArray(forKey: Keys.kept) ?? [])
        trashIDs = defaults.stringArray(forKey: Keys.trash) ?? []
        newestFirst = defaults.object(forKey: Keys.newestFirst) as? Bool ?? true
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

        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: !newestFirst)]
        let result = PHAsset.fetchAssets(with: .image, options: options)

        let kept = keptIDs
        let trashSet = Set(trashIDs)
        var pending: [PHAsset] = []
        var trashed: [String: PHAsset] = [:]
        var stillKept = Set<String>()

        result.enumerateObjects { asset, _, _ in
            let id = asset.localIdentifier
            if trashSet.contains(id) {
                trashed[id] = asset
            } else if kept.contains(id) {
                stillKept.insert(id)
            } else {
                pending.append(asset)
            }
        }

        queue = pending
        trash = trashIDs.compactMap { trashed[$0] }
        keptIDs = stillKept            // 清掉已經不存在的照片紀錄
        history = []
        save()
        isLoading = false
    }

    // MARK: - 滑動決定

    func decide(_ asset: PHAsset, _ decision: SwipeDecision) {
        guard let index = queue.firstIndex(where: { $0.localIdentifier == asset.localIdentifier }) else { return }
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
        queue.insert(last.asset, at: 0)
        save()
    }

    /// 從待刪除清單救回一張照片，放回卡片最上面
    func restore(_ asset: PHAsset) {
        let id = asset.localIdentifier
        trash.removeAll { $0.localIdentifier == id }
        history.removeAll { $0.asset.localIdentifier == id }
        queue.insert(asset, at: 0)
        save()
    }

    /// 真正刪除。iOS 會跳出系統確認視窗，照片會移到「最近刪除」（30 天內可復原）。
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

    /// 清除「已保留」紀錄，讓所有照片重新出現（待刪除清單不受影響）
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
