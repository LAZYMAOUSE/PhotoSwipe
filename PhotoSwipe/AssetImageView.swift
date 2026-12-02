import Photos
import SwiftUI

/// 顯示一張 PHAsset 的圖片，依畫面大小向相簿要對應解析度的圖（支援 iCloud 照片）。
/// - `.fill`：填滿框框（超出部分裁掉），用在待刪除清單的小縮圖
/// - `.fit`：完整顯示整張照片，空白處用模糊的同一張照片填滿，用在滑動卡片
struct AssetImageView: View {
    let asset: PHAsset
    var contentMode: ContentMode = .fill

    @StateObject private var loader = AssetImageLoader()
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color(.secondarySystemBackground)
                if let image = loader.image {
                    if contentMode == .fit {
                        // 模糊背景
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .blur(radius: 30)
                            .overlay(Color.black.opacity(0.25))
                            .clipped()
                        // 完整照片
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(width: geo.size.width, height: geo.size.height)
                    } else {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                    }
                } else {
                    ProgressView()
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
            .onAppear {
                let target = CGSize(width: geo.size.width * displayScale,
                                    height: geo.size.height * displayScale)
                loader.load(asset: asset, targetSize: target,
                            contentMode: contentMode == .fit ? .aspectFit : .aspectFill)
            }
            .onDisappear { loader.cancel() }
        }
    }
}

@MainActor
final class AssetImageLoader: ObservableObject {
    @Published var image: UIImage?
    private var requestID: PHImageRequestID?

    func load(asset: PHAsset, targetSize: CGSize, contentMode: PHImageContentMode = .aspectFill) {
        guard requestID == nil, image == nil, targetSize.width > 0 else { return }

        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic   // 先給模糊縮圖，再換成清晰版
        options.resizeMode = .fast
        options.isNetworkAccessAllowed = true   // 照片在 iCloud 上也能下載

        requestID = PHImageManager.default().requestImage(
            for: asset,
            targetSize: targetSize,
            contentMode: contentMode,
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

/// 全螢幕查看照片，可雙指縮放、雙擊放大，點一下或往下滑關閉
struct FullScreenPhotoView: View {
    let asset: PHAsset
    @Environment(\.dismiss) private var dismiss

    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            FullResolutionImage(asset: asset)
                .scaleEffect(scale)
                .offset(offset)
                .gesture(
                    MagnifyGesture()
                        .onChanged { scale = max(1, lastScale * $0.magnification) }
                        .onEnded { _ in
                            lastScale = scale
                            if scale == 1 { resetPosition() }
                        }
                        .simultaneously(with:
                            DragGesture()
                                .onChanged { value in
                                    if scale > 1 {
                                        offset = CGSize(width: lastOffset.width + value.translation.width,
                                                        height: lastOffset.height + value.translation.height)
                                    } else {
                                        offset = CGSize(width: 0, height: max(0, value.translation.height))
                                    }
                                }
                                .onEnded { value in
                                    if scale > 1 {
                                        lastOffset = offset
                                    } else if value.translation.height > 120 {
                                        dismiss()
                                    } else {
                                        withAnimation(.spring) { offset = .zero }
                                    }
                                }
                        )
                )
                .onTapGesture(count: 2) {
                    withAnimation(.spring) {
                        if scale > 1 {
                            scale = 1; lastScale = 1; resetPosition()
                        } else {
                            scale = 2.5; lastScale = 2.5
                        }
                    }
                }
                .onTapGesture { if scale == 1 { dismiss() } }
        }
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title)
                    .foregroundStyle(.white, .white.opacity(0.25))
                    .padding()
            }
        }
        .statusBarHidden()
    }

    private func resetPosition() {
        offset = .zero
        lastOffset = .zero
    }
}

/// 載入接近原始解析度的照片（放大時才清楚）
private struct FullResolutionImage: View {
    let asset: PHAsset
    @StateObject private var loader = AssetImageLoader()

    var body: some View {
        Group {
            if let image = loader.image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                ProgressView().tint(.white)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear {
            // 最長邊 3000px，夠清楚又不會太吃記憶體
            let w = CGFloat(asset.pixelWidth), h = CGFloat(asset.pixelHeight)
            let ratio = min(1, 3000 / max(w, h, 1))
            loader.load(asset: asset, targetSize: CGSize(width: w * ratio, height: h * ratio),
                        contentMode: .aspectFit)
        }
        .onDisappear { loader.cancel() }
    }
}
