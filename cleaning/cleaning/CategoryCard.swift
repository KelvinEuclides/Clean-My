import SwiftUI

struct CategoryCard: View {
    @Binding var category: CleanCategory
    @State private var expanded = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Toggle("", isOn: $category.isEnabled)
                    .labelsHidden()
                    .controlSize(.small)
                    .onChange(of: category.isEnabled) { _, val in
                        for i in category.items.indices { category.items[i].isSelected = val }
                    }

                Image(systemName: category.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(category.color)
                    .frame(width: 32, height: 32)
                    .background(category.color.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 2) {
                    Text(category.name).font(.headline)
                    Text(category.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if category.scannedBytes > 0 {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(CleanEngine.fmt(category.selectedBytes))
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                        if category.scannedBytes != category.selectedBytes {
                            Text("de \(CleanEngine.fmt(category.scannedBytes))")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else if category.isScanning {
                    ProgressView().scaleEffect(0.5)
                }

                Button {
                    withAnimation(.spring(response: 0.3)) { expanded.toggle() }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.spring(response: 0.3)) { expanded.toggle() }
            }

            if expanded {
                VStack(spacing: 0) {
                    Divider().padding(.horizontal, 16)
                    ForEach($category.items) { $item in
                        if item.bytes > 0 || item.isWarning {
                            ItemRow(item: $item, categoryColor: category.color)
                        }
                    }
                }
            }
        }
        .appleCard()
    }
}

struct ItemRow: View {
    @Binding var item: CleanItem
    let categoryColor: Color

    var body: some View {
        HStack(spacing: 12) {
            Toggle("", isOn: $item.isSelected)
                .labelsHidden()
                .controlSize(.small)
                .disabled(item.isWarning)

            Image(systemName: item.icon)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .frame(width: 16)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(item.isWarning ? .secondary : .primary)
                    .lineLimit(1)
                
                if !item.details.isEmpty {
                    Text(item.details)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }

            if item.isWarning {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }

            Spacer()

            Text(item.display)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}
