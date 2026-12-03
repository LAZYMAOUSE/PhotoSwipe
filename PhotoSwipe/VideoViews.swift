import AVKit
import Photos
import SwiftUI

/// 從相簿載入影片並建立播放器（支援 iCloud 影片）
@MainActor
final class VideoLoader: ObservableObject {
    @Published private(set) var player: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var requestID: PHImageRequestID?
    private var wantsPlay = false

    func load(asset: PHAsset, loop: Bool, muted: Bool) {
        guard player == nil, requestID == nil else { return }

        let options = PHVideoRequestOptions()
        options.isNetworkAccessAllowed = true
        options.deliveryMode = .automatic

        requestID = PHImageManager.default().requestPlayerItem(forVideo: asset, options: options) {
            @Sendable [weak self] item, _ in
            guard let item else { return }
            Task { @MainActor in self?.attach(item, loop: loop, muted: muted) }
        }
    }

    private func attach(_ item: AVPlayerItem, loop: Bool, muted: Bool) {
        requestID = nil
        let player = AVQueuePlayer()
        player.isMuted = muted
        if loop {
            looper = AVPlayerLooper(player: player, templateItem: item)
        } else {
            player.replaceCurrentItem(with: item)
        }
        self.player = player
        if wantsPlay { player.play() }
    }

    func play() {
        wantsPlay = true
        player?.play()
    }

    func pause() {
        wantsPlay = false
        player?.pause()
    }

    func stop() {
        pause()
        if let requestID {
            PHImageManager.default().cancelImageRequest(requestID)
        }
        requestID = nil
    }
}

/// 卡片上的影片：先顯示封面，輪到它在最上面時自動靜音循環播放
struct InlineVideoView: View {
    let asset: PHAsset
    let isActive: Bool
    @StateObject private var loader = VideoLoader()

    var body: some View {
        ZStack {
            AssetImageView(asset: asset, contentMode: .fit)   // 封面 + 模糊背景
            if let player = loader.player {
                PlayerLayerView(player: player)
                    .allowsHitTesting(false)
            }
        }
        .onAppear { update(isActive) }
        .onChange(of: isActive) { _, active in update(active) }
        .onDisappear { loader.stop() }
    }

    private func update(_ active: Bool) {
        if active {
            loader.load(asset: asset, loop: true, muted: true)
            loader.play()
        } else {
            loader.pause()
        }
    }
}

/// 沒有控制列的播放畫面（不會搶走卡片的拖曳手勢）
struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer

    func makeUIView(context: Context) -> PlayerUIView {
        let view = PlayerUIView()
        view.playerLayer.videoGravity = .resizeAspect
        view.playerLayer.player = player
        return view
    }

    func updateUIView(_ view: PlayerUIView, context: Context) {
        view.playerLayer.player = player
    }
}

final class PlayerUIView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}

/// 全螢幕播放影片（有聲音和系統控制列）
struct FullScreenVideoView: View {
    let asset: PHAsset
    @Environment(\.dismiss) private var dismiss
    @StateObject private var loader = VideoLoader()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let player = loader.player {
                VideoPlayer(player: player)
                    .ignoresSafeArea()
            } else {
                ProgressView().tint(.white)
            }
        }
        .overlay(alignment: .topLeading) {
            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title)
                    .foregroundStyle(.white, .white.opacity(0.25))
                    .padding()
            }
        }
        .onAppear {
            // 靜音模式下也要有聲音
            try? AVAudioSession.sharedInstance().setCategory(.playback)
            loader.load(asset: asset, loop: false, muted: false)
            loader.play()
        }
        .onDisappear {
            loader.stop()
            try? AVAudioSession.sharedInstance().setCategory(.ambient)
        }
    }
}
