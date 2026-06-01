import SwiftUI

struct MainWindowView: View {
    @Environment(CleanEngine.self) private var engine
    @State private var selection: String? = "overview"

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selection)
        } detail: {
            ScanAreaView(activeView: selection ?? "overview")
        }
        .environment(engine)
        .frame(minWidth: 920, minHeight: 620)
        .onAppear { engine.refreshDiskUsage() }
    }
}

// MARK: - Sidebar
struct SidebarView: View {
    @Environment(CleanEngine.self) private var engine
    @Binding var selection: String?

    var body: some View {
        List(selection: $selection) {
            Section {
                Label(String(localized: "NAV_OVERVIEW"), systemImage: "gauge.medium")
                    .tag("overview")
            }
            
            Section(String(localized: "NAV_MAINTENANCE")) {
                Label(String(localized: "NAV_OPTIMIZATION"), systemImage: "bolt.shield.fill")
                    .tag("maintenance")
            }
            
            Section(String(localized: "NAV_CLEANUP")) {
                ForEach(engine.categories) { cat in
                    Label {
                        HStack {
                            Text(cat.name)
                            Spacer()
                            if cat.scannedBytes > 0 {
                                Text(CleanEngine.fmt(cat.scannedBytes))
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } icon: {
                        Image(systemName: cat.icon)
                            .foregroundStyle(cat.color)
                    }
                    .tag(cat.id)
                }
            }
        }
        .listStyle(.sidebar)
        .navigationSplitViewColumnWidth(min: 220, ideal: 240, max: 280)
        
        if engine.totalBytes > 0 {
            VStack(spacing: 8) {
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: engine.diskUsageRatio)
                        .progressViewStyle(.linear)
                        .tint(engine.diskUsageRatio > 0.85 ? .red : .blue)
                    
                    let usageFormat = NSLocalizedString("%@ %@ %@ %@", comment: "")
                    Text(String(format: usageFormat, engine.usedDisplay, String(localized: "USED"), String(localized: "OF"), engine.totalDisplay))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
    }
}

// MARK: - Main Scan Area
struct ScanAreaView: View {
    @Environment(CleanEngine.self) private var engine
    let activeView: String

    var body: some View {
        Group {
            switch activeView {
            case "maintenance": OptimizationView()
            default:
                if let cat = engine.categories.first(where: { $0.id == activeView }) {
                    SingleCategoryView(categoryID: cat.id)
                } else {
                    OverviewView()
                }
            }
        }
        .environment(engine)
    }
}

// MARK: - Optimization View
struct OptimizationView: View {
    @Environment(CleanEngine.self) private var engine
    
    var body: some View {
        @Bindable var eng = engine
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(String(localized: "MAINT_TITLE"))
                            .font(.title2.bold())
                        Text(String(localized: "MAINT_SUBTITLE"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.bottom, 10)

                    ForEach($eng.optimizations) { $task in
                        HStack(spacing: 16) {
                            Toggle("", isOn: $task.isSelected)
                                .labelsHidden()
                                .controlSize(.small)
                            
                            Image(systemName: task.icon)
                                .font(.title3)
                                .foregroundStyle(.blue)
                                .frame(width: 32)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(task.name).font(.headline)
                                Text(task.description)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                            
                            Text(task.status)
                                .font(.caption.bold())
                                .foregroundStyle(task.status == String(localized: "MAINT_STATUS_DONE") ? .green : .secondary)
                        }
                        .padding()
                        .appleCard()
                    }
                }
                .padding(32)
            }
            
            maintenanceBar
        }
        .background(VisualEffectView(material: .windowBackground, blendingMode: .withinWindow))
        .navigationTitle(String(localized: "MAINT_TITLE"))
    }
    
    private var maintenanceBar: some View {
        let selectedCount = engine.optimizations.filter { $0.isSelected }.count
        return HStack {
            VStack(alignment: .leading) {
                let tasksFormat = NSLocalizedString("MAINT_SELECTED_TASKS", comment: "")
                Text(String(format: tasksFormat, selectedCount))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(engine.statusText)
                    .font(.headline)
            }
            Spacer()
            
            if engine.scanPhase == .maintenance {
                ProgressView(value: engine.progress)
                    .frame(width: 100)
                    .padding(.trailing, 10)
            }

            Button {
                Task { await engine.runMaintenance() }
            } label: {
                Text(String(localized: "MAINT_BUTTON"))
                    .frame(minWidth: 160)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(selectedCount == 0 || engine.isScanning)
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 20)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Single Category Focus View
struct SingleCategoryView: View {
    @Environment(CleanEngine.self) private var engine
    let categoryID: String

    var body: some View {
        @Bindable var eng = engine
        if let idx = engine.categories.firstIndex(where: { $0.id == categoryID }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    CategoryCard(category: $eng.categories[idx])
                        .padding(.horizontal)
                }
                .padding(.vertical, 20)
            }
            .navigationTitle(engine.categories[idx].name)
        }
    }
}
