import SwiftUI
import KairoKit

/// Minimal shell wired to `KairoKit` — UI intentionally left blank, ready to build on.
@main
struct KairoApp: App {
    var body: some Scene {
        WindowGroup("Kairo") {
            EmptyView()
                .frame(minWidth: 960, minHeight: 600)
                .onAppear {
                    _ = KairoClient.apiVersion
                }
        }
    }
}
