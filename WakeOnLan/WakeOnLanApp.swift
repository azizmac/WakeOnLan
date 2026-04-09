import SwiftUI

@main
struct WakeOnLanApp: App {
    @State private var store = DeviceStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
        .defaultSize(width: 800, height: 600)
    }
}
