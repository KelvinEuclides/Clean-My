import SwiftUI

struct StorageBarView: View {
    let categories: [SpaceCategory]
    let totalBytes: Int64
    let freeBytes:  Int64

    private var usedBytes: Int64 { totalBytes - freeBytes }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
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
                Text("\(CleanEngine.fmt(usedBytes)) usados")
                    .font(.headline)
                Text("de \(CleanEngine.fmt(totalBytes))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(CleanEngine.fmt(freeBytes)) livres")
                    .font(.subheadline.bold())
                    .foregroundStyle(.green)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(categories) { cat in
                        legendChip(cat)
                    }
                    HStack(spacing: 6) {
                        Circle().fill(.secondary.opacity(0.2)).frame(width: 8, height: 8)
                        Text("Livre").font(.caption.bold())
                        Text(CleanEngine.fmt(freeBytes)).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding()
        .appleCard()
    }

    private func legendChip(_ cat: SpaceCategory) -> some View {
        HStack(spacing: 6) {
            Circle().fill(cat.color.gradient).frame(width: 8, height: 8)
            Text(cat.name).font(.caption.bold())
            Text(cat.display).font(.caption).foregroundStyle(.secondary)
        }
    }
}
