import AppKit
import SwiftUI

final class QuickNoteViewModel: ObservableObject {
    @Published var items: [QuickNoteItem] = []
    @Published var searchText: String = ""
    @Published var selectedType: ItemType? = nil
    @Published var showingAddForm: Bool = false
    @Published var copiedItemId: UUID? = nil
    @Published var editingItem: QuickNoteItem? = nil

    private let storage = StorageManager()

    var filteredItems: [QuickNoteItem] {
        var result = items
        if let type = selectedType {
            result = result.filter { $0.type == type }
        }
        if !searchText.isEmpty {
            let query = searchText.lowercased()
            result = result.filter {
                $0.title.lowercased().contains(query) ||
                $0.content.lowercased().contains(query)
            }
        }
        return result.sorted { $0.createdAt > $1.createdAt }
    }

    init() {
        items = storage.loadItems()
    }

    func addItem(title: String, content: String, type: ItemType) {
        let item = QuickNoteItem(title: title, content: content, type: type)
        items.append(item)
        save()
    }

    func updateItem(_ item: QuickNoteItem) {
        if let idx = items.firstIndex(where: { $0.id == item.id }) {
            items[idx] = item
            save()
        }
    }

    func deleteItem(id: UUID) {
        items.removeAll { $0.id == id }
        save()
    }

    func copyToClipboard(item: QuickNoteItem) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(item.content, forType: .string)
        copiedItemId = item.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            if self?.copiedItemId == item.id {
                self?.copiedItemId = nil
            }
        }
    }

    private func save() {
        storage.saveItems(items)
    }
}
