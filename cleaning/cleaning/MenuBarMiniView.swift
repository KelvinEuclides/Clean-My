import SwiftUI
import AppKit

struct MenuBarMiniView: View {
    @Environment(CleanEngine.self) private var engine
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .foregroundStyle(.blue.gradient)
                    .font(.headline)
                Text("CleanMy macOS").font(.headline)
                Spacer()
                statusDot
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(.ultraThinMaterial)

            VStack(spacing: 16) {
                // Disk bar
                diskSection

                VStack(spacing: 8) {
                    // Open main window button
                    Button {
                        NSApp.activate(ignoringOtherApps: true)
                        openWindow(id: "main")
                    } label: {
                        Label("Abrir CleanMy", systemImage: "macwindow")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

                    // Quick Fast Scan
                    Button {
                        Task { await engine.fastScan() }
                    } label: {
                        HStack {
                            if engine.isScanning {
                                ProgressView().scaleEffect(0.5).frame(width: 14)
                            } else {
                                Image(systemName: "bolt.fill")
                            }
                            Text(engine.isScanning ? "Analisando..." : "Fast Scan")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(engine.isScanning)
                }
            }
            .padding(16)

            // Scan progress (shown when scanning)
            if engine.isScanning {
                ProgressView(value: engine.progress)
                    .progressViewStyle(.linear)
                    .frame(height: 2)
                    .tint(.blue)
                    .transition(.opacity)
            }
        }
        .frame(width: 280)
        .background(VisualEffectView(material: .popover, blendingMode: .withinWindow))
        .onAppear { engine.refreshDiskUsage() }
    }

    private var statusDot: some View {
        Circle()
            .fill(engine.isScanning ? Color.orange : Color.green)
            .frame(width: 8, height: 8)
            .shadow(color: (engine.isScanning ? Color.orange : Color.green).opacity(0.5), radius: 2)
    }

    private var diskSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Disco").font(.caption.bold()).foregroundStyle(.secondary)
                Spacer()
                Text(engine.usedDisplay).font(.caption.monospacedDigit())
            }
            
            ProgressView(value: engine.diskUsageRatio)
                .progressViewStyle(.linear)
                .tint(engine.diskUsageRatio > 0.85 ? .red : .blue)
            
            Text("\(engine.freeDisplay) livres de \(engine.totalDisplay)")
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
    }
}
