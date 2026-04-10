import AppKit
import Foundation

final class TaskViewModel: ObservableObject {
    @Published var tasks: [TaskItem] = []
    @Published var newTaskText: String = ""
    @Published var isAnalyzing: Bool = false
    @Published var showCompleted: Bool = false
    @Published var showSettings: Bool = false
    @Published var apiKeyInput: String = ""
    @Published var baseURLInput: String = ""
    @Published var modelInput: String = ""

    private let storage: TaskStorage

    var isAIEnabled: Bool { AIService.shared.isEnabled }

    var sortedTasks: [TaskItem] {
        let active = tasks.filter { !$0.isCompleted }
            .sorted { $0.priority < $1.priority } // urgent first
        let completed = tasks.filter { $0.isCompleted }
            .sorted { ($0.completedAt ?? $0.createdAt) > ($1.completedAt ?? $1.createdAt) }
        return showCompleted ? active + completed : active
    }

    var stats: (total: Int, completed: Int, urgent: Int) {
        let active = tasks.filter { !$0.isCompleted }
        return (
            total: active.count,
            completed: tasks.filter { $0.isCompleted }.count,
            urgent: active.filter { $0.priority == .urgent || $0.priority == .high }.count
        )
    }

    init() {
        self.storage = TaskStorage()
        self.tasks = storage.loadTasks()
    }

    // MARK: - Add Task (with AI analysis)

    func addTask() {
        let text = newTaskText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }

        isAnalyzing = true
        let inputText = text
        newTaskText = ""

        AIService.shared.analyzeTask(inputText) { [weak self] analysis in
            guard let self = self else { return }
            let task = TaskItem(
                title: inputText,
                priority: analysis.priority,
                aiSuggestion: analysis.suggestion
            )
            self.tasks.append(task)
            self.isAnalyzing = false
            self.save()
        }
    }

    func toggleComplete(_ task: TaskItem) {
        guard let idx = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[idx].isCompleted.toggle()
        tasks[idx].completedAt = tasks[idx].isCompleted ? Date() : nil
        save()
    }

    func deleteTask(id: UUID) {
        tasks.removeAll { $0.id == id }
        save()
    }

    func updatePriority(_ task: TaskItem, to priority: TaskPriority) {
        guard let idx = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[idx].priority = priority
        save()
    }

    func clearCompleted() {
        tasks.removeAll { $0.isCompleted }
        save()
    }

    func configureAI() {
        let key = apiKeyInput.trimmingCharacters(in: .whitespaces)
        guard !key.isEmpty else { return }
        let base = baseURLInput.trimmingCharacters(in: .whitespaces)
        let model = modelInput.trimmingCharacters(in: .whitespaces)
        AIService.shared.configure(
            apiKey: key,
            baseURL: base.isEmpty ? nil : base,
            model: model.isEmpty ? nil : model
        )
        apiKeyInput = ""
        showSettings = false
    }

    private func save() {
        storage.saveTasks(tasks)
    }
}

// MARK: - Task Storage

final class TaskStorage {
    private let fileURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("QuickNote", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("tasks.json")
    }

    func loadTasks() -> [TaskItem] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([TaskItem].self, from: data)) ?? []
    }

    func saveTasks(_ tasks: [TaskItem]) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(tasks) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
