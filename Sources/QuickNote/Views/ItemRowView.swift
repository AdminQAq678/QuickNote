import SwiftUI

struct ItemRowView: View {
    let item: QuickNoteItem
    @EnvironmentObject var viewModel: QuickNoteViewModel
    @State private var isHovering = false

    private var isCopied: Bool {
        viewModel.copiedItemId == item.id
    }

    private var typeColor: Color {
        switch item.type {
        case .note: return .blue
        case .snippet: return .purple
        case .command: return .green
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            // Type icon
            Image(systemName: item.type.icon)
                .font(.system(size: 14))
                .foregroundStyle(typeColor)
                .frame(width: 24)

            // Content
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.system(size: 13, weight: .medium))
                    .lineLimit(1)
                MarkdownPreviewView(source: item.content, lineLimit: 1)
            }

            Spacer()

            // Right side
            if isCopied {
                Label("已复制", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.green)
                    .transition(.opacity)
            } else if isHovering {
                HStack(spacing: 4) {
                    Button(action: { viewModel.editingItem = item }) {
                        Image(systemName: "pencil.circle")
                            .font(.system(size: 15))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("编辑")

                    Button(action: { viewModel.copyToClipboard(item: item) }) {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 15))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("复制到剪贴板")

                    Button(action: { viewModel.deleteItem(id: item.id) }) {
                        Image(systemName: "trash")
                            .font(.system(size: 15))
                            .foregroundStyle(.red.opacity(0.7))
                    }
                    .buttonStyle(.plain)
                    .help("删除")
                }
                .transition(.opacity)
            } else {
                Text(relativeDate(item.createdAt))
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isHovering ? Color.primary.opacity(0.05) : Color.clear)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            viewModel.copyToClipboard(item: item)
        }
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovering = hovering
            }
        }
        .animation(.easeInOut(duration: 0.2), value: isCopied)
    }

    private func relativeDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
