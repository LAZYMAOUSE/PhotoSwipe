import Photos
import SwiftUI

/// 顯示一張 PHAsset 的圖片，依畫面大小向相簿要對應解析度的圖（支援 iCloud 照片）。
struct AssetImageView: View {
    let asset: PHAsset
    @StateObject private var loader = AssetImageLoader()
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color(.secondarySystemBackground)
                if let image = loader.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                } else {
                    ProgressView()
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
            .onAppear {
                let target = CGSize(width: geo.size.width * displayScale,
                                    height: geo.size.height * displayScale)
                loader.load(asset: asset, targetSize: target)
            }
            .onDisappear { loader.cancel() }
        }
    }
}

@MainActor
final class AssetImageLoader: ObservableObject {
    @Published var image: UIImage?
    private var requestID: PHImageRequestID?

    func load(asset: PHAsset, targetSize: CGSize) {
        guard requestID == nil, image == nil, targetSize.width > 0 else { return }

        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic   // 先給模糊縮圖，再換成清晰版
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true   // 照片在 iCloud 上也能下載

        requestID = PHImageManager.default().requestImage(
            for: asset,
            targetSize: targetSize,
            contentMode: .aspectFill,
            options: options
        ) { @Sendable [weak self] image, _ in
            guard let image else { return }
            Task { @MainActor in self?.image = image }
        }
    }

    func cancel() {
        if let requestID {
            PHImageManager.default().cancelImageRequest(requestID)
        }
        requestID = nil
    }
}
