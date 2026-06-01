import Foundation
import AppKit
import SwiftUI
import WebKit

// MARK: - Core Models
enum ScanPhase: Sendable { case idle, scanning, results, cleaning, maintenance }

struct SpaceCategory: Identifiable, Sendable {
    let id = UUID()
    let name: String
    let icon: String
    let color: Color
    var bytes: Int64 = 0
    var display: String { CleanEngine.fmt(bytes) }
}

struct FileInfo: Sendable {
    let name: String
    let size: Int64
    init(name: String, size: Int64) { self.name = name; self.size = size }
}

struct PathMetadata: Sendable {
    var size: Int64 = 0
    var count: Int = 0
    var samples: [String] = []
    var largestFiles: [FileInfo] = []
    init() {}
}

// MARK: - Engine
@Observable @MainActor
final class CleanEngine {
    var scanPhase: ScanPhase = .idle
    var progress: Double = 0
    var statusText = String(localized: "STATUS_READY")
    var freedBytes: Int64 = 0
    var justFinished = false
    var isFullDiskAccessGranted = false
    var scriptLog = ""
    var isScriptRunning = false
    
    var categories: [CleanCategory] = CleanCategory.makeAll()
    var optimizations: [OptimizeTask] = CleanCategory.makeDefaultOptimizations()
    var spaceCategories: [SpaceCategory] = []
    
    private(set) var totalBytes: Int64 = 0
    private(set) var freeBytes:  Int64 = 0
    var isScanningDisk = false

    var diskUsageRatio: Double { totalBytes > 0 ? Double(totalBytes - freeBytes) / Double(totalBytes) : 0 }
    var isScanning: Bool { scanPhase == .scanning || isScanningDisk || scanPhase == .maintenance }
    var usedDisplay: String { Self.fmt(totalBytes - freeBytes) }
    var freeDisplay: String { Self.fmt(freeBytes) }
    var totalDisplay: String { Self.fmt(totalBytes) }
    var freedDisplay: String { Self.fmt(freedBytes) }
    var totalSelectedBytes: Int64 { categories.reduce(0) { $0 + $1.selectedBytes } }

    init() {
        checkFullDiskAccess()
        refreshDiskUsage()
    }

    func checkFullDiskAccess() {
        let path = "/Library/Application Support/com.apple.TCC/TCC.db"
        isFullDiskAccessGranted = FileManager.default.isReadableFile(atPath: path)
    }

    func requestFullDiskAccess() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    func runMaintenance() async {
        scanPhase = .maintenance
        progress = 0
        let selectedTasks = optimizations.filter { $0.isSelected }
        let total = Double(selectedTasks.count)
        var done = 0.0

        for i in optimizations.indices {
            guard optimizations[i].isSelected else { continue }
            optimizations[i].status = String(localized: "MAINT_STATUS_PROCESSING")
            let format = NSLocalizedString("STATUS_OPTIMIZING", comment: "")
            statusText = String(format: format, optimizations[i].name)
            await performOptimization(named: optimizations[i].name)
            optimizations[i].status = String(localized: "MAINT_STATUS_DONE")
            done += 1
            progress = done / max(total, 1)
        }

        statusText = String(localized: "STATUS_DONE")
        scanPhase = .idle
        justFinished = true
        refreshDiskUsage()
    }

    private func performOptimization(named name: String) async {
        if name.contains("RAM") || name.contains("Memória") {
            _ = try? Process.run(URL(fileURLWithPath: "/usr/bin/purge"), arguments: [])
        } else if name.contains("DNS") || name.contains("Rede") {
            _ = try? Process.run(URL(fileURLWithPath: "/usr/bin/dscacheutil"), arguments: ["-flushcache"])
        } else if name.contains("Launch") || name.contains("Abrir") {
            let path = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
            _ = try? Process.run(URL(fileURLWithPath: path), arguments: ["-kill", "-r", "-domain", "local", "-domain", "system", "-domain", "user"])
        } else if name.contains("Spotlight") {
            _ = try? Process.run(URL(fileURLWithPath: "/usr/bin/mdutil"), arguments: ["-E", "/"])
        } else if name.contains("Notif") {
            killProcess(named: "NotificationCenter")
        } else if name.contains("Dock") || name.contains("Finder") {
            killProcess(named: "Dock"); killProcess(named: "Finder")
        }
        try? await Task.sleep(nanoseconds: 500_000_000)
    }

    private func killProcess(named name: String) {
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/killall"); p.arguments = [name]
        try? p.run()
    }

    func fastScan() async {
        guard scanPhase == .idle else { return }
        scanPhase = .scanning; justFinished = false; progress = 0; statusText = String(localized: "STATUS_SCANNING")

        await withTaskGroup(of: (Int, [CleanItem]).self) { group in
            for i in categories.indices {
                group.addTask {
                    let items = await self.scanItemsParallel(self.categories[i].items)
                    return (i, items)
                }
            }
            for await (idx, items) in group { categories[idx].items = items }
        }

        progress = 1.0; statusText = String(localized: "STATUS_DONE"); scanPhase = .results; await scanDiskBar()
    }

    private func scanItemsParallel(_ items: [CleanItem]) async -> [CleanItem] {
        var updated = items
        await withTaskGroup(of: (Int, PathMetadata).self) { group in
            for i in items.indices {
                group.addTask {
                    var meta = PathMetadata()
                    for path in items[i].paths {
                        if path == "URLCache" {
                            let usage = await MainActor.run { Int64(URLCache.shared.currentDiskUsage) }
                            meta.size += usage; meta.count += 1; meta.samples.append("cache")
                        } else {
                            let m = await self.measurePathNative(path)
                            meta.size += m.size; meta.count += m.count
                            meta.samples.append(contentsOf: m.samples)
                            meta.largestFiles.append(contentsOf: m.largestFiles)
                        }
                    }
                    return (i, meta)
                }
            }
            for await (idx, meta) in group {
                let topFiles = meta.largestFiles.sorted { $0.size > $1.size }.prefix(5)
                let fileInfo = topFiles.map { "\($0.name) (\(CleanEngine.fmt($0.size)))" }.joined(separator: "\n• ")
                let finalSamples = Array(Set(meta.samples)).prefix(3).joined(separator: ", ")
                
                updated[idx].bytes = meta.size
                updated[idx].fileCount = meta.count
                
                let cleanStr = String(localized: "CLEAN")
                let largestStr = String(localized: "LARGEST")
                let format = NSLocalizedString("FILE_COUNT", comment: "")
                let filesStr = String(format: format, meta.count, finalSamples)
                
                updated[idx].details = meta.count > 0 ? "\(filesStr)" + (fileInfo.isEmpty ? "" : "\n\(largestStr):\n• \(fileInfo)") : cleanStr
            }
        }
        return updated
    }

    nonisolated func measurePathNative(_ path: String) async -> PathMetadata {
        let url = URL(fileURLWithPath: path)
        let fm = FileManager.default
        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: path, isDirectory: &isDir) else { return PathMetadata() }
        
        if !isDir.boolValue {
            let size = (try? fm.attributesOfItem(atPath: path)[.size] as? Int64) ?? 0
            var m = PathMetadata(); m.size = size; m.count = 1; m.samples = [url.pathExtension]
            m.largestFiles = [FileInfo(name: url.lastPathComponent, size: size)]
            return m
        }
        
        return await withCheckedContinuation { cont in
            let resourceKeys: [URLResourceKey] = [.fileSizeKey, .isDirectoryKey, .nameKey]
            guard let enumerator = fm.enumerator(at: url, includingPropertiesForKeys: resourceKeys, options: [.skipsHiddenFiles]) else {
                cont.resume(returning: PathMetadata()); return
            }
            var meta = PathMetadata(); var extensions = Set<String>(); var largestFiles: [FileInfo] = []
            
            for case let fileURL as URL in enumerator {
                autoreleasepool {
                    if let resources = try? fileURL.resourceValues(forKeys: Set(resourceKeys)), let isDir = resources.isDirectory, !isDir {
                        let size = Int64(resources.fileSize ?? 0)
                        meta.size += size
                        meta.count += 1
                        
                        if largestFiles.count < 10 {
                            largestFiles.append(FileInfo(name: fileURL.lastPathComponent, size: size))
                            largestFiles.sort { $0.size > $1.size }
                        } else if size > (largestFiles.last?.size ?? 0) {
                            largestFiles.removeLast()
                            largestFiles.append(FileInfo(name: fileURL.lastPathComponent, size: size))
                            largestFiles.sort { $0.size > $1.size }
                        }

                        if extensions.count < 5 {
                            let ext = fileURL.pathExtension.lowercased()
                            if !ext.isEmpty { extensions.insert(ext) }
                        }
                    }
                }
            }
            meta.samples = Array(extensions)
            meta.largestFiles = largestFiles
            cont.resume(returning: meta)
        }
    }

    func cleanSelected() async {
        guard scanPhase == .results else { return }
        scanPhase = .cleaning; progress = 0; statusText = String(localized: "STATUS_CLEANING")
        var totalFreed: Int64 = 0
        for catIdx in categories.indices {
            let itemsToClean = categories[catIdx].items.filter { $0.isSelected && !$0.isWarning && $0.bytes > 0 }
            if itemsToClean.isEmpty { continue }
            await withTaskGroup(of: Int64.self) { group in
                for item in itemsToClean {
                    group.addTask {
                        var freed: Int64 = 0
                        for path in item.paths {
                            if path == "URLCache" {
                                await MainActor.run { URLCache.shared.removeAllCachedResponses() }
                                freed += item.bytes
                            } else {
                                freed += await self.deleteParallel(path)
                            }
                        }
                        return freed
                    }
                }
                for await freed in group { totalFreed += freed }
            }
            for i in categories[catIdx].items.indices {
                if categories[catIdx].items[i].isSelected && !categories[catIdx].items[i].isWarning {
                    categories[catIdx].items[i].bytes = 0; categories[catIdx].items[i].details = String(localized: "CLEAN")
                }
            }
        }
        freedBytes = totalFreed; justFinished = true; progress = 1.0; statusText = String(localized: "STATUS_DONE"); scanPhase = .idle; refreshDiskUsage()
    }

    private nonisolated func deleteParallel(_ path: String) async -> Int64 {
        let fm = FileManager.default
        guard fm.fileExists(atPath: path) else { return 0 }
        let items = (try? fm.contentsOfDirectory(atPath: path)) ?? []
        return await withTaskGroup(of: Int64.self) { group in
            for item in items {
                let fullPath = (path as NSString).appendingPathComponent(item)
                group.addTask {
                    let size = Int64((try? fm.attributesOfItem(atPath: fullPath))?[.size] as? Int64 ?? 0)
                    do { try FileManager.default.removeItem(atPath: fullPath); return size } catch { return 0 }
                }
            }
            return await group.reduce(0, +)
        }
    }

    func refreshDiskUsage() {
        let attrs = try? FileManager.default.attributesOfFileSystem(forPath: "/")
        totalBytes = attrs?[.systemSize] as? Int64 ?? 0
        freeBytes  = attrs?[.systemFreeSize] as? Int64 ?? 0
    }

    func scanDiskBar() async {
        guard !isScanningDisk else { return }
        isScanningDisk = true; let h = NSHomeDirectory()
        let targets: [(String, String, Color)] = [
            ("/Applications", String(localized: "NAV_CLEANUP", defaultValue: "Applications"), .blue),
            ("/System", "macOS", .gray),
            ("/Library", String(localized: "CAT_SYSTEM_NAME", defaultValue: "System"), .secondary),
            ("/private/var/vm", String(localized: "TASK_RAM_NAME", defaultValue: "Virtual Memory"), .purple),
            ("\(h)/Library/Developer", String(localized: "CAT_DEV_NAME", defaultValue: "Development"), Color(hex: "EF4444")),
            ("\(h)/Library/Application Support", String(localized: "CAT_BROWSER_NAME", defaultValue: "App Data"), .purple),
            ("\(h)/Library/Caches", "Caches", .cyan),
            ("\(h)/Downloads", "Downloads", .orange),
            ("\(h)/Pictures", String(localized: "CAT_LARGE_NAME", defaultValue: "Photos"), Color(hex: "F472B6")),
            ("\(h)/Documents", String(localized: "CAT_LARGE_NAME", defaultValue: "Documents"), .green)
        ]
        var results: [SpaceCategory] = []
        for (path, name, color) in targets {
            let m = await measurePathNative(path)
            if m.size > 10_485_760 { results.append(SpaceCategory(name: name, icon: "internaldrive", color: color, bytes: m.size)) }
        }
        let measured = results.reduce(0) { $0 + $1.bytes }; let usedTotal = totalBytes - freeBytes; let outros = max(0, usedTotal - measured)
        if outros > 100_485_760 { 
            results.append(SpaceCategory(name: String(localized: "CAT_SYSTEM_NAME", defaultValue: "System Data"), icon: "cpu.fill", color: .indigo.opacity(0.4), bytes: outros)) 
        }
        spaceCategories = results.sorted { $0.bytes > $1.bytes }; isScanningDisk = false
    }

    static func fmt(_ bytes: Int64) -> String {
        let b = Double(bytes)
        if b >= 1_099_511_627_776 { return String(format: "%.1f TB", b / 1_099_511_627_776) }
        if b >= 1_073_741_824 { return String(format: "%.1f GB", b / 1_073_741_824) }
        if b >= 1_048_576 { return String(format: "%.1f MB", b / 1_048_576) }
        if b >= 1_024 { return String(format: "%.1f KB", b / 1_024) }
        return "\(bytes) B"
    }
}
