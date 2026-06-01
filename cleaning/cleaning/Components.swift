import SwiftUI

// MARK: - Native Background
struct AppleBackground: View {
    var body: some View {
        VisualEffectView(material: .windowBackground, blendingMode: .withinWindow)
            .ignoresSafeArea()
    }
}

// MARK: - Stat chip
struct StatChip: View {
    let icon: String; let label: String; let value: String; let fill: Color
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(fill.gradient)
            VStack(alignment: .leading, spacing: 0) {
                Text(label)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.headline)
                    .contentTransition(.numericText())
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .appleCard()
    }
}

// MARK: - Completion badge
struct CompletionBadge: View {
    let freed: String
    @State private var scale = 0.5
    @State private var opacity = 0.0
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(.green)
            VStack(alignment: .leading, spacing: 0) {
                Text("Tudo limpo!").font(.headline)
                Text("Libertou \(freed)").font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .appleCard()
        .scaleEffect(scale).opacity(opacity)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { scale = 1; opacity = 1 }
        }
    }
}

// MARK: - Progress ring
struct ScanProgressRing: View {
    let progress: Double
    let statusText: String
    var size: CGFloat = 140
    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle().stroke(Color.primary.opacity(0.05), lineWidth: 10).frame(width: size, height: size)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        LinearGradient(colors: [.blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .frame(width: size, height: size)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.5, dampingFraction: 0.7), value: progress)
                
                VStack(spacing: -2) {
                    Text("\(Int(progress * 100))%")
                        .font(.system(size: size * 0.22, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                    Text("Concluído")
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)
                }
            }
            Text(statusText)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(2).multilineTextAlignment(.center).frame(maxWidth: size + 60)
                .id(statusText).transition(.opacity).animation(.easeInOut(duration: 0.2), value: statusText)
        }
    }
}
