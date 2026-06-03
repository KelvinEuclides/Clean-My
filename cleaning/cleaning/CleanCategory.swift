import Foundation
import SwiftUI

// MARK: - Item (leaf node, single deletable entity)
struct CleanItem: Identifiable {
    let id         = UUID()
    let name:  String
    let paths: [String]
    let icon:  String
    var bytes: Int64  = 0
    var isSelected    = true
    var isWarning     = false
    
    var fileCount: Int = 0
    var details: String = ""

    var display: String { CleanEngine.fmt(bytes) }

    init(_ name: String, _ paths: [String], icon: String, warning: Bool = false) {
        self.name = name; self.paths = paths
        self.icon = icon; self.isWarning = warning
    }
}

// MARK: - Category (group of related items)
struct CleanCategory: Identifiable {
    let id:       String
    let name:     String
    let icon:     String
    let color:    Color
    let subtitle: String
    var items:    [CleanItem]
    var isEnabled      = true
    var isScanning     = false

    var scannedBytes: Int64  { items.reduce(0) { $0 + $1.bytes } }
    var selectedBytes: Int64 { items.filter { $0.isSelected && !$0.isWarning && $0.bytes > 0 }.reduce(0) { $0 + $1.bytes } }
}

// MARK: - Optimization Task
struct OptimizeTask: Identifiable, Sendable {
    let id = UUID()
    let name: String
    let description: String
    let icon: String
    var isSelected = true
    var status: String = String(localized: "MAINT_STATUS_PENDING")
}

// MARK: - Default category definitions
extension CleanCategory {
    static func makeAll() -> [CleanCategory] {
        let h = NSHomeDirectory()
        return [
            CleanCategory(
                id: "system", 
                name: String(localized: "CAT_SYSTEM_NAME"), 
                icon: "cpu.fill",
                color: .blue, 
                subtitle: String(localized: "CAT_SYSTEM_SUB"),
                items: [
                    CleanItem(String(localized: "Caches do utilizador", defaultValue: "Caches do utilizador"), ["\(h)/Library/Caches"], icon: "clock.arrow.circlepath"),
                    CleanItem(String(localized: "Logs do sistema", defaultValue: "Logs do sistema"), ["\(h)/Library/Logs", "/Library/Logs", "/var/log"], icon: "doc.text.fill"),
                    CleanItem(String(localized: "Ficheiros temporários", defaultValue: "Ficheiros temporários"), ["/private/tmp", "/private/var/tmp", NSTemporaryDirectory()], icon: "clock.fill"),
                    CleanItem(String(localized: "GPU & Metal Caches", defaultValue: "GPU & Metal Caches"), ["/private/var/folders"], icon: "sparkles", warning: true),
                    CleanItem(String(localized: "Updates descarregados", defaultValue: "Updates descarregados"), ["/Library/Updates"], icon: "arrow.down.circle"),
                    CleanItem(String(localized: "Relatórios de erro", defaultValue: "Relatórios de erro"), ["\(h)/Library/Logs/DiagnosticReports", "/Library/Logs/DiagnosticReports"], icon: "exclamationmark.triangle.fill"),
                    CleanItem(String(localized: "Cache de containers", defaultValue: "Cache de containers"), ["\(h)/Library/Containers"], icon: "square.stack.3d.up.fill"),
                ]
            ),
            CleanCategory(
                id: "system_data",
                name: String(localized: "CAT_SYSTEM_DATA_NAME"),
                icon: "cpu.fill",
                color: .indigo,
                subtitle: String(localized: "CAT_SYSTEM_DATA_SUB"),
                items: [
                    CleanItem(String(localized: "ITEM_WALLPAPERS_NAME"), ["\(h)/Library/Application Support/com.apple.wallpaper"], icon: "photo.on.rectangle.angled"),
                    CleanItem(String(localized: "ITEM_UPDATE_SNAPSHOTS_NAME"), ["macos_update_snapshots"], icon: "clock.arrow.circlepath", warning: true),
                    CleanItem(String(localized: "ITEM_APP_CACHES_NAME"), [
                        "\(h)/Library/Application Support/Claude/Cache",
                        "\(h)/Library/Application Support/Claude/vm_bundles",
                        "\(h)/Library/Application Support/Spotify/PersistentCache"
                    ], icon: "square.stack.3d.up"),
                    CleanItem(String(localized: "ITEM_ANDROID_NAME"), [
                        "\(h)/Library/Android/sdk/system-images",
                        "\(h)/.android/avd",
                        "\(h)/.android/cache"
                    ], icon: "play.circle", warning: true),
                ]
            ),
            CleanCategory(
                id: "browser", 
                name: String(localized: "CAT_BROWSER_NAME"), 
                icon: "globe",
                color: .purple, 
                subtitle: String(localized: "CAT_BROWSER_SUB"),
                items: [
                    CleanItem("Safari", ["\(h)/Library/Caches/com.apple.Safari", "\(h)/Library/Safari/LocalStorage"], icon: "safari"),
                    CleanItem("Google Chrome", ["\(h)/Library/Application Support/Google/Chrome/Default/Cache", "\(h)/Library/Caches/Google/Chrome"], icon: "globe"),
                    CleanItem("Firefox", ["\(h)/Library/Application Support/Firefox/Profiles", "\(h)/Library/Caches/Firefox"], icon: "globe"),
                    CleanItem(String(localized: "Caches de rede", defaultValue: "Caches de rede"), ["URLCache"], icon: "network"),
                ]
            ),
            CleanCategory(
                id: "developer", 
                name: String(localized: "CAT_DEV_NAME"), 
                icon: "hammer.fill",
                color: Color(hex: "EF4444"), 
                subtitle: String(localized: "CAT_DEV_SUB"),
                items: [
                    CleanItem("Xcode DerivedData", ["\(h)/Library/Developer/Xcode/DerivedData"], icon: "hammer.fill"),
                    CleanItem("Xcode Archives", ["\(h)/Library/Developer/Xcode/Archives"], icon: "archivebox.fill"),
                    CleanItem("iOS Device Support", ["\(h)/Library/Developer/Xcode/iOS DeviceSupport"], icon: "iphone"),
                    CleanItem(String(localized: "Simuladores iOS", defaultValue: "Simuladores iOS"), ["\(h)/Library/Developer/CoreSimulator/Devices"], icon: "square.on.square", warning: true),
                    CleanItem("npm & Homebrew", ["\(h)/.npm", "\(h)/Library/Caches/Homebrew", "/usr/local/var/homebrew/locks"], icon: "server.rack"),
                ]
            ),
            CleanCategory(
                id: "trash", 
                name: String(localized: "CAT_TRASH_NAME"), 
                icon: "trash.fill",
                color: .gray, 
                subtitle: String(localized: "CAT_TRASH_SUB"),
                items: [
                    CleanItem(String(localized: "Reciclagem", defaultValue: "Reciclagem"), ["\(h)/.Trash"], icon: "trash.fill"),
                ]
            ),
            CleanCategory(
                id: "large_files", 
                name: String(localized: "CAT_LARGE_NAME"), 
                icon: "doc.zipper",
                color: .orange, 
                subtitle: String(localized: "CAT_LARGE_SUB"),
                items: [
                    CleanItem("Downloads", ["\(h)/Downloads"], icon: "arrow.down.circle.fill"),
                    CleanItem(String(localized: "Documentos pesados", defaultValue: "Documentos pesados"), ["\(h)/Documents"], icon: "doc.text.fill", warning: true),
                ]
            )
        ]
    }
    
    static func makeDefaultOptimizations() -> [OptimizeTask] {
        return [
            OptimizeTask(name: String(localized: "TASK_RAM_NAME"), description: String(localized: "TASK_RAM_DESC"), icon: "memorychip"),
            OptimizeTask(name: String(localized: "TASK_DNS_NAME"), description: String(localized: "TASK_DNS_DESC"), icon: "network"),
            OptimizeTask(name: String(localized: "TASK_LS_NAME"), description: String(localized: "TASK_LS_DESC"), icon: "arrow.triangle.2.circlepath"),
            OptimizeTask(name: String(localized: "TASK_SPOT_NAME"), description: String(localized: "TASK_SPOT_DESC"), icon: "magnifyingglass"),
            OptimizeTask(name: String(localized: "TASK_NOTIF_NAME"), description: String(localized: "TASK_NOTIF_DESC"), icon: "bell.badge"),
            OptimizeTask(name: String(localized: "TASK_DOCK_NAME"), description: String(localized: "TASK_DOCK_DESC"), icon: "macwindow"),
        ]
    }
}
