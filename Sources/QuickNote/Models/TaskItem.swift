import Foundation

enum TaskPriority: Int, Codable, CaseIterable, Comparable {
    case urgent = 0    // 紧急
    case high = 1      // 高
    case medium = 2    // 中
    case low = 3       // 低

    var label: String {
        switch self {
        case .urgent: return "紧急"
        case .high: return "高"
        case .medium: return "中"
        case .low: return "低"
        }
    }

    var icon: String {
        switch self {
        case .urgent: return "flame.fill"
        case .high: return "arrow.up.circle.fill"
        case .medium: return "minus.circle.fill"
        case .low: return "arrow.down.circle.fill"
        }
    }

    var colorName: String {
        switch self {
        case .urgent: return "red"
        case .high: return "orange"
        case .medium: return "blue"
        case .low: return "gray"
        }
    }

    static func < (lhs: TaskPriority, rhs: TaskPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

struct TaskItem: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var priority: TaskPriority
    var aiSuggestion: String?
    var isCompleted: Bool
    let createdAt: Date
    var completedAt: Date?

    init(
        id: UUID = UUID(),
        title: String,
        priority: TaskPriority = .medium,
        aiSuggestion: String? = nil,
        isCompleted: Bool = false,
        createdAt: Date = Date(),
        completedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.priority = priority
        self.aiSuggestion = aiSuggestion
        self.isCompleted = isCompleted
        self.createdAt = createdAt
        self.completedAt = completedAt
    }
}
