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
        .onChange(of: engine.currentTab) { _, newValue in
            selection = newValue
        }
        .onChange(of: selection) { _, newValue in
            if let newValue {
                engine.currentTab = newValue
            }
        }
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

            Section(String(localized: "NAV_SUPPORT")) {
                Button {
                    if let url = URL(string: "https://github.com/KelvinEuclides/Clean-My/issues") {
                        NSWorkspace.shared.open(url)
                    }
                } label: {
                    Label(String(localized: "NAV_REPORT_ISSUE"), systemImage: "exclamationmark.bubble")
                }
                .buttonStyle(.plain)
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
            if engine.scanPhase == .cleaning {
                CleaningProgressView()
            } else if engine.justFinished && engine.scanPhase == .idle {
                CleanCompletionView()
            } else {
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
        }
        .environment(engine)
    }
}

// MARK: - Dedicated Cleaning Views
struct CleaningProgressView: View {
    @Environment(CleanEngine.self) private var engine

    var body: some View {
        VStack {
            Spacer()
            VStack(spacing: 32) {
                Text(String(localized: "CLEANING_TITLE"))
                    .font(.title2.bold())
                ScanProgressRing(progress: engine.progress, statusText: engine.statusText, size: 160)
            }
            .padding(40)
            .appleCard()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(VisualEffectView(material: .windowBackground, blendingMode: .withinWindow))
    }
}

struct CleanCompletionView: View {
    @Environment(CleanEngine.self) private var engine
    @State private var animateCheckmark = false

    var body: some View {
        VStack {
            Spacer()
            VStack(spacing: 24) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 72))
                    .foregroundStyle(.green.gradient)
                    .symbolEffect(.bounce, value: animateCheckmark)
                
                Text(String(localized: "CLEAN_COMPLETED"))
                    .font(.title.bold())
                
                let freedFormat = NSLocalizedString("FREED_SPACE", comment: "")
                Text(String(format: freedFormat, engine.freedDisplay))
                    .font(.title3.bold())
                    .foregroundStyle(.secondary)
                
                Button {
                    engine.resetToIdle()
                } label: {
                    Text(String(localized: "BUTTON_DONE"))
                        .font(.headline)
                        .frame(minWidth: 140, minHeight: 32)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.top, 16)
            }
            .padding(48)
            .appleCard()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(VisualEffectView(material: .windowBackground, blendingMode: .withinWindow))
        .onAppear {
            animateCheckmark.toggle()
        }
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
