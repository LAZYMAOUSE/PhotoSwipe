import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var library: PhotoLibraryManager
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            switch library.authorizationStatus {
            case .authorized, .limited:
                SwipeScreen()
            case .notDetermined:
                PermissionView()
            default:
                DeniedView()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { library.refreshAuthorization() }
        }
    }
}

struct PermissionView: View {
    @EnvironmentObject private var library: PhotoLibraryManager

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "photo.stack")
                .font(.system(size: 72))
                .foregroundStyle(.tint)
            Text("滑滑整理相簿")
                .font(.largeTitle.bold())
            Text("右滑保留、左滑刪除，\n快速清理你的相簿。")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button("允許存取照片") {
                Task { await library.requestAccess() }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding()
    }
}

struct DeniedView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        ContentUnavailableView {
            Label("無法存取照片", systemImage: "lock.fill")
        } description: {
            Text("請到「設定」>「隱私權與安全性」>「照片」，允許這個 App 存取「完整取用」。")
        } actions: {
            Button("前往設定") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
            .buttonStyle(.borderedProminent)
        }
    }
}
