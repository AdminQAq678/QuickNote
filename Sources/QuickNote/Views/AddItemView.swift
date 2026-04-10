import SwiftUI

struct AddItemView: View {
    @EnvironmentObject var viewModel: QuickNoteViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var content: String
    @State private var type: ItemType

    private let editingId: UUID?
    private var isEditing: Bool { editingId != nil }

    init(editing item: QuickNoteItem? = nil) {
        self.editingId = item?.id
        _title = State(initialValue: item?.title ?? "")
        _content = State(initialValue: item?.content ?? "")
        _type = State(initialValue: item?.type ?? .note)
    }

    private var isValid: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty &&
        !content.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            Text(isEditing ? "编辑条目" : "新建条目")
                .font(.headline)

            // Type picker
            Picker("类型", selection: $type) {
                ForEach(ItemType.allCases, id: \.self) { t in
                    Label(t.rawValue, systemImage: t.icon).tag(t)
                }
            }
            .pickerStyle(.segmented)

            // Title
            TextField("标题", text: $title)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 13))

            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text("内容")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                MarkdownEditorView(
                    text: $content,
                    isMonospaced: type == .command || type == .snippet
                )
                .frame(minHeight: 100)
            }

            // Buttons
            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(isEditing ? "保存" : "添加") {
                    saveItem()
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!isValid)
            }
        }
        .padding(20)
        .frame(width: 420, height: 380)
    }

    private func saveItem() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespaces)
        let trimmedContent = content.trimmingCharacters(in: .whitespaces)

        if let id = editingId, var existing = viewModel.items.first(where: { $0.id == id }) {
            existing.title = trimmedTitle
            existing.content = trimmedContent
            existing.type = type
            viewModel.updateItem(existing)
        } else {
            viewModel.addItem(title: trimmedTitle, content: trimmedContent, type: type)
        }
    }
}
