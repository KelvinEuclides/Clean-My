import SwiftUI

// MARK: - Apple Design System Tokens
enum AppleDesign {
    static let radius: CGFloat = 10
    static let sidebarWidth: CGFloat = 240
    
    // Standard macOS-like Palette
    static let accent = Color.accentColor
    static let secondaryText = Color.secondary
    static let tertiaryText = Color(nsColor: .tertiaryLabelColor)
    
    // Backgrounds
    static let windowBg = Color(nsColor: .windowBackgroundColor)
    static let controlBg = Color(nsColor: .controlBackgroundColor)
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: .alphanumerics.inverted)
        var int = UInt64(0)
        Scanner(string: hex).scanHexInt64(&int)
        self.init(
            red:   Double((int >> 16) & 0xFF) / 255,
            green: Double((int >> 8)  & 0xFF) / 255,
            blue:  Double(int         & 0xFF) / 255
        )
    }
}

// MARK: - Native-style Card
struct AppleCard: ViewModifier {
    var background: AnyView
    var radius: CGFloat
    
    func body(content: Content) -> some View {
        content
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .overlay(
                RoundedRectangle(cornerRadius: radius)
                    .stroke(Color.primary.opacity(0.1), lineWidth: 0.5)
            )
            .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

extension View {
    func appleCard(radius: CGFloat = AppleDesign.radius) -> some View {
        modifier(AppleCard(background: AnyView(VisualEffectView(material: .contentBackground, blendingMode: .withinWindow)), radius: radius))
    }
}

// MARK: - Visual Effect View (Vibrancy)
struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode
    
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }
    
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}
