import SwiftUI

@main
struct PhotoSwipeApp: App {
    @StateObject private var library = PhotoLibraryManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(library)
        }
    }
}
