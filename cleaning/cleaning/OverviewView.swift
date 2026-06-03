import SwiftUI

struct OverviewView: View {
    @Environment(CleanEngine.self) private var engine

    var body: some View {
        @Bindable var eng = engine
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 24) {
                    if !engine.isFullDiskAccessGranted {
                        permissionBanner
                    }
                    
                    if let updateItem = engine.categories.flatMap({ $0.items }).first(where: { $0.paths.contains("macos_update_snapshots") }), updateItem.bytes > 0 {
                        updateIssueBanner
                    }
                    
                    storageSection
                    
                    if engine.scanPhase == .idle {
                        welcomeSection
                    }
                    
                    scanButtons
                    
                    if engine.scanPhase == .scanning {
                        scanProgressSection
                    }
                    
                    if engine.scanPhase == .results {
                        categoryResults
                    }
                    
                    VStack {
                        Text(String(localized: "DISCLAIMER_TEXT"))
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.top, 24)
                    }
                }
                .padding(32)
            }
            if engine.scanPhase == .results {
                cleanBar
            }
        }
        .background(VisualEffectView(material: .windowBackground, blendingMode: .withinWindow))
        .navigationTitle(String(localized: "OVERVIEW_TITLE"))
    }

    private var welcomeSection: some View {
        VStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 48))
                .foregroundStyle(.blue.gradient)
                .padding(.bottom, 8)
            Text(String(localized: "WELCOME_TITLE"))
                .font(.title.bold())
            Text(String(localized: "WELCOME_SUBTITLE"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 20)
    }

    private var storageSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !engine.spaceCategories.isEmpty {
                StorageBarView(
                    categories: engine.spaceCategories,
                    totalBytes: engine.totalBytes,
                    freeBytes:  engine.freeBytes
                )
            } else {
                HStack(spacing: 20) {
                    MetricGauge(title: String(localized: "DISK_GAGE"), value: engine.diskUsageRatio, color: .blue)
                    VStack(alignment: .leading, spacing: 4) {
                        let usedFormat = NSLocalizedString("%@ %@ %@ %@", comment: "")
                        Text(String(format: usedFormat, engine.usedDisplay, String(localized: "USED"), String(localized: "OF"), engine.totalDisplay))
                            .font(.headline)
                        Text("\(engine.freeDisplay) \(String(localized: "FREE"))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding()
                .appleCard()
                .task { await engine.scanDiskBar() }
            }
        }
    }

    private var scanButtons: some View {
        HStack(spacing: 20) {
            Button {
                Task { await engine.fastScan() }
            } label: {
                Label(String(localized: "SCAN_DEEP"), systemImage: "bolt.fill")
                    .frame(maxWidth: .infinity, minHeight: 40)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(engine.isScanning)
        }
    }

    private var scanProgressSection: some View {
        VStack(spacing: 12) {
            HStack {
                Text(engine.statusText)
                    .font(.headline)
                Spacer()
                Text("\(Int(engine.progress * 100))%")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: engine.progress)
                .progressViewStyle(.linear)
                .tint(engine.scanPhase == .cleaning ? .red : .blue)
        }
        .padding()
        .appleCard()
    }

    private var categoryResults: some View {
        @Bindable var eng = engine
        return VStack(spacing: 12) {
            ForEach(eng.categories.indices, id: \.self) { i in
                if eng.categories[i].scannedBytes > 0 || eng.categories[i].items.contains(where: { $0.isWarning }) {
                    CategoryCard(category: $eng.categories[i])
                }
            }
        }
    }

    private var completionRow: some View {
        HStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title)
                .foregroundStyle(.green)
            VStack(alignment: .leading) {
                Text(String(localized: "CLEAN_COMPLETED"))
                    .font(.headline)
                let freedFormat = NSLocalizedString("FREED_SPACE", comment: "")
                Text(String(format: freedFormat, engine.freedDisplay))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding()
        .appleCard()
    }

    private var permissionBanner: some View {
        HStack(spacing: 16) {
            Image(systemName: "lock.shield.fill")
                .font(.title2)
                .foregroundStyle(.orange)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "PERM_FDA_TITLE"))
                    .font(.headline)
                Text(String(localized: "PERM_FDA_SUB"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer()
            
            Button(String(localized: "PERM_FDA_BUTTON")) {
                engine.requestFullDiskAccess()
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .appleCard()
    }

    private var updateIssueBanner: some View {
        HStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.title2)
                .foregroundStyle(.orange)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "UPDATE_ISSUE_TITLE"))
                    .font(.headline)
                Text(String(localized: "UPDATE_ISSUE_SUB"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Spacer()
            
            Button(String(localized: "UPDATE_ISSUE_BUTTON")) {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preferences.softwareupdate") {
                    NSWorkspace.shared.open(url)
                }
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .appleCard()
    }

    private var cleanBar: some View {
        let bytes = engine.totalSelectedBytes
        return HStack {
            VStack(alignment: .leading) {
                Text(String(localized: "SELECTED"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(CleanEngine.fmt(bytes))
                    .font(.title3.bold())
            }
            Spacer()
            Button {
                Task { await engine.cleanSelected() }
            } label: {
                Text(String(localized: "BUTTON_CLEAN"))
                    .frame(minWidth: 160)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .controlSize(.large)
            .disabled(bytes == 0)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 20)
        .background(.ultraThinMaterial)
    }
}

struct MetricGauge: View {
    let title: String
    let value: Double
    let color: Color
    
    var body: some View {
        Gauge(value: value) {
            Text(title).font(.caption.bold())
        } currentValueLabel: {
            Text("\(Int(value * 100))%").font(.caption2)
        }
        .gaugeStyle(.accessoryCircular)
        .tint(color)
        .scaleEffect(1.2)
    }
}
