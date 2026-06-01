import SwiftUI
import AppKit

@main
struct CleaningApp: App {
    @State private var engine = CleanEngine()

    var body: some Scene {
        // Full app window
        WindowGroup(id: "main") {
            MainWindowView()
                .environment(engine)
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
        .defaultSize(width: 960, height: 660)

        // Menu bar status icon
        MenuBarExtra {
            MenuBarMiniView()
                .environment(engine)
        } label: {
            MenuBarLabel(isRunning: engine.isScanning)
        }
        .menuBarExtraStyle(.window)
    }
}

private struct MenuBarLabel: View {
    let isRunning: Bool
    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: isRunning ? "gear" : "sparkles")
                .symbolEffect(.rotate.byLayer, isActive: isRunning)
            if isRunning { Text("···").font(.system(size: 9, weight: .black)) }
        }
        .animation(.default, value: isRunning)
    }
}
