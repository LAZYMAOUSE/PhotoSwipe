import Photos
import SwiftUI

enum SwipeDirection {
    case left   // 刪除
    case right  // 保留
}

/// 可左右拖曳的照片卡片
struct SwipeCardView: View {
    let asset: PHAsset
    let isTop: Bool
    /// 按下底部按鈕時，由外部觸發卡片飛出
    let trigger: SwipeDirection?
    let onSwiped: (SwipeDirection) -> Void

    @State private var offset: CGSize = .zero
    @State private var isFlying = false
    @State private var showFullScreen = false
    @State private var sizeText: String?

    private let threshold: CGFloat = 110

    private var keepProgress: Double { Double(min(max(offset.width / threshold, 0), 1)) }
    private var deleteProgress: Double { Double(min(max(-offset.width / threshold, 0), 1)) }

    var body: some View {
        media
            .overlay {
                // 拖曳時整張卡片染上綠色 / 紅色
                Color.green.opacity(keepProgress * 0.25)
                Color.red.opacity(deleteProgress * 0.25)
            }
            .overlay(alignment: .bottomLeading) { dateLabel }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(alignment: .topLeading) {
                StampLabel(text: "保留", color: .green)
                    .rotationEffect(.degrees(-15))
                    .padding(28)
                    .opacity(keepProgress)
            }
            .overlay(alignment: .topTrailing) {
                StampLabel(text: "刪除", color: .red)
                    .rotationEffect(.degrees(15))
                    .padding(28)
                    .opacity(deleteProgress)
            }
            .shadow(color: .black.opacity(isTop ? 0.2 : 0.05), radius: 10, y: 4)
            .offset(offset)
            .rotationEffect(.degrees(Double(offset.width / 20)), anchor: .bottom)
            .gesture(dragGesture, including: isTop && !isFlying ? .all : .none)
            .onTapGesture { if isTop && !isFlying { showFullScreen = true } }
            .fullScreenCover(isPresented: $showFullScreen) {
                if asset.isVideo {
                    FullScreenVideoView(asset: asset)
                } else {
                    FullScreenPhotoView(asset: asset)
                }
            }
            .task(id: asset.localIdentifier) {
                if asset.isVideo { sizeText = asset.fileSize.byteText }
            }
            .onChange(of: trigger) { _, newValue in
                if isTop, let newValue { flyOut(newValue) }
            }
    }

    @ViewBuilder
    private var media: some View {
        if asset.isVideo {
            InlineVideoView(asset: asset, isActive: isTop && !isFlying && !showFullScreen)
        } else {
            AssetImageView(asset: asset, contentMode: .fit)
        }
    }

    @ViewBuilder
    private var dateLabel: some View {
        VStack(alignment: .leading, spacing: 4) {
            if asset.isVideo {
                HStack(spacing: 6) {
                    Image(systemName: "play.fill")
                    Text(asset.durationText)
                    if let sizeText { Text("· \(sizeText)") }
                    Spacer()
                    Image(systemName: "speaker.slash.fill")
                        .font(.caption)
                        .opacity(0.8)
                }
                .font(.headline.monospacedDigit())
            }
            if let date = asset.creationDate {
                Text(date, format: .dateTime.year().month().day().hour().minute())
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .top, endPoint: .bottom)
        )
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { offset = $0.translation }
            .onEnded { value in
                let dx = value.translation.width
                let predicted = value.predictedEndTranslation.width
                if dx > threshold || predicted > threshold * 2.5 {
                    flyOut(.right)
                } else if dx < -threshold || predicted < -threshold * 2.5 {
                    flyOut(.left)
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                        offset = .zero
                    }
                }
            }
    }

    private func flyOut(_ direction: SwipeDirection) {
        guard !isFlying else { return }
        isFlying = true
        let x: CGFloat = direction == .right ? 1000 : -1000
        withAnimation(.easeOut(duration: 0.25)) {
            offset = CGSize(width: x, height: offset.height + 60)
        } completion: {
            onSwiped(direction)
        }
    }
}

struct StampLabel: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 34, weight: .heavy))
            .foregroundStyle(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .overlay(
                RoundedRectangle(cornerRadius: 8).stroke(color, lineWidth: 4)
            )
    }
}
