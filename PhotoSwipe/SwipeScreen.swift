import SwiftUI

/// 主畫面：卡片堆疊 + 底部按鈕
struct SwipeScreen: View {
    @EnvironmentObject private var library: PhotoLibraryManager
    @State private var trigger: SwipeDirection?
    @State private var showTrash = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                ZStack {
                    if library.isLoading {
                        ProgressView("載入照片中…")
                    } else if library.queue.isEmpty {
                        DoneView(showTrash: $showTrash)
                    } else {
                        cardStack
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal)
                .padding(.top, 8)

                controls

                Text("← 左滑刪除　點照片放大　右滑保留 →")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.bottom, 8)
            .navigationTitle("剩下 \(library.queue.count) 張")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { menu }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showTrash = true } label: {
                        Label("\(library.trash.count)", systemImage: "trash")
                            .labelStyle(.titleAndIcon)
                    }
                    .tint(library.trash.isEmpty ? .secondary : .red)
                }
            }
            .sheet(isPresented: $showTrash) { TrashView() }
            .sensoryFeedback(.impact(weight: .light), trigger: library.history.count)
        }
    }

    // 最多疊 3 張，最上面那張可以拖
    private var cardStack: some View {
        let visible = Array(library.queue.prefix(3).enumerated()).reversed()
        return ZStack {
            ForEach(Array(visible), id: \.element.localIdentifier) { item in
                let index = item.offset
                let asset = item.element
                SwipeCardView(
                    asset: asset,
                    isTop: index == 0,
                    trigger: index == 0 ? trigger : nil
                ) { direction in
                    library.decide(asset, direction == .right ? .keep : .delete)
                    trigger = nil
                }
                .scaleEffect(1 - CGFloat(index) * 0.04)
                .offset(y: CGFloat(index) * 14)
                .allowsHitTesting(index == 0)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8),
                   value: library.queue.first?.localIdentifier)
    }

    private var controls: some View {
        let busy = trigger != nil
        return HStack(spacing: 36) {
            CircleButton(systemName: "xmark", color: .red) { trigger = .left }
                .disabled(library.queue.isEmpty || busy)

            CircleButton(systemName: "arrow.uturn.backward", color: .orange, size: 50) {
                withAnimation { library.undo() }
            }
            .disabled(library.history.isEmpty || busy)

            CircleButton(systemName: "heart.fill", color: .green) { trigger = .right }
                .disabled(library.queue.isEmpty || busy)
        }
    }

    private var menu: some View {
        Menu {
            Section("已保留 \(library.keptCount) 張") {
                Picker("排序", selection: $library.newestFirst) {
                    Text("由新到舊").tag(true)
                    Text("由舊到新").tag(false)
                }
            }
            Button("重新讀取相簿", systemImage: "arrow.clockwise") {
                library.loadAssets()
            }
            Button("重設已保留紀錄", systemImage: "arrow.counterclockwise", role: .destructive) {
                library.resetKept()
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
    }
}

struct DoneView: View {
    @EnvironmentObject private var library: PhotoLibraryManager
    @Binding var showTrash: Bool

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 64))
                .foregroundStyle(.green)
            Text("全部整理完畢！")
                .font(.title2.bold())
            Text("已保留 \(library.keptCount) 張，待刪除 \(library.trash.count) 張")
                .foregroundStyle(.secondary)
            if !library.trash.isEmpty {
                Button { showTrash = true } label: {
                    Label("檢視並刪除", systemImage: "trash")
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
            }
        }
        .padding()
    }
}

struct CircleButton: View {
    let systemName: String
    let color: Color
    var size: CGFloat = 66
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size * 0.4, weight: .bold))
                .foregroundStyle(color)
                .frame(width: size, height: size)
                .background(
                    Circle()
                        .fill(Color(.systemBackground))
                        .shadow(color: .black.opacity(0.15), radius: 6, y: 3)
                )
        }
        .opacity(isEnabled ? 1 : 0.4)
    }
}
