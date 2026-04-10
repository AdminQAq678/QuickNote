import Foundation

enum ItemType: String, Codable, CaseIterable {
    case note = "笔记"
    case snippet = "代码片段"
    case command = "命令"

    var icon: String {
        switch self {
        case .note: return "note.text"
        case .snippet: return "chevron.left.forwardslash.chevron.right"
        case .command: return "terminal"
        }
    }

    var color: String {
        switch self {
        case .note: return "blue"
        case .snippet: return "purple"
        case .command: return "green"
        }
    }
}

struct QuickNoteItem: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var content: String
    var type: ItemType
    let createdAt: Date

    init(id: UUID = UUID(), title: String, content: String, type: ItemType, createdAt: Date = Date()) {
        self.id = id
        self.title = title
        self.content = content
        self.type = type
        self.createdAt = createdAt
    }
}
