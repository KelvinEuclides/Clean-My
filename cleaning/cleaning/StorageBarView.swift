import SwiftUI

struct StorageBarView: View {
    @Environment(CleanEngine.self) private var engine
    let categories: [SpaceCategory]
    let totalBytes: Int64
    let freeBytes:  Int64

    private var usedBytes: Int64 { totalBytes - freeBytes }
    
    @State private var showMacOSAlert = false
    @State private var showSystemDataAlert = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            GeometryReader { geo in
                HStack(spacing: 1) {
                    ForEach(categories) { cat in
                        let ratio = totalBytes > 0 ? Double(cat.bytes) / Double(totalBytes) : 0
                        Rectangle()
                            .fill(cat.color.gradient)
                            .frame(width: max(2, geo.size.width * ratio))
                    }
                    let used = categories.reduce(0.0) { $0 + (totalBytes > 0 ? Double($1.bytes) / Double(totalBytes) : 0) }
                    Rectangle()
                        .fill(Color.secondary.opacity(0.1))
                        .frame(width: max(0, geo.size.width * (1.0 - used)))
                }
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .frame(height: 20)
            .background(Color.secondary.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 6))

            HStack(alignment: .firstTextBaseline) {
                Text("\(CleanEngine.fmt(usedBytes)) \(String(localized: "USED"))")
                    .font(.headline)
                Text("\(String(localized: "OF")) \(CleanEngine.fmt(totalBytes))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(CleanEngine.fmt(freeBytes)) \(String(localized: "FREE"))")
                    .font(.subheadline.bold())
                    .foregroundStyle(.green)
            }

            Divider()

            VStack(spacing: 0) {
                ForEach(categories) { cat in
                    VStack(spacing: 0) {
                        HStack(spacing: 12) {
                            Image(systemName: cat.icon)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(cat.color)
                                .frame(width: 28, height: 28)
                                .background(cat.color.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                            
                            Text(cat.name)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.primary)
                            
                            Spacer()
                            
                            Text(cat.display)
                                .font(.system(size: 13, weight: .regular).monospacedDigit())
                                .foregroundStyle(.secondary)
                            
                            Button {
                                if cat.path == nil {
                                    showSystemDataAlert = true
                                } else if cat.path == "/System" {
                                    showMacOSAlert = true
                                } else if let path = cat.path {
                                    NSWorkspace.shared.open(URL(fileURLWithPath: path))
                                }
                            } label: {
                                Image(systemName: "info.circle")
                                    .font(.system(size: 14))
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 8)
                        
                        if cat.id != categories.last?.id {
                            Divider()
                                .opacity(0.5)
                        }
                    }
                }
            }
        }
        .padding()
        .appleCard()
        .alert(String(localized: "ALERT_MACOS_TITLE"), isPresented: $showMacOSAlert) {
            Button(String(localized: "ALERT_OK"), role: .cancel) {}
        } message: {
            Text(String(localized: "ALERT_MACOS_DESC"))
        }
        .alert(String(localized: "ALERT_SYSTEM_DATA_TITLE"), isPresented: $showSystemDataAlert) {
            Button(String(localized: "ALERT_GO_TO_CLEANUP")) {
                engine.currentTab = "system_data"
            }
            Button(String(localized: "ALERT_OK"), role: .cancel) {}
        } message: {
            Text(String(localized: "ALERT_SYSTEM_DATA_DESC"))
        }
    }
}
