import Foundation

/// AI service using OpenAI-compatible API for task priority analysis.
///
/// Configure via:
///   - Environment: QUICKNOTE_API_KEY, QUICKNOTE_API_BASE (optional), QUICKNOTE_MODEL (optional)
///   - In-app settings panel
///   - Defaults to https://api.openai.com/v1 if no base URL set
///
/// Works with: OpenAI, Ollama, vLLM, LM Studio, DeepSeek, any OpenAI-compatible endpoint.
final class AIService {
    static let shared = AIService()

    private var apiKey: String?
    private var baseURL: String
    private var model: String
    private let session = URLSession.shared

    var isEnabled: Bool { apiKey != nil && !apiKey!.isEmpty }
    var currentBaseURL: String { baseURL }
    var currentModel: String { model }

    private init() {
        self.baseURL = "https://api.openai.com/v1"
        self.model = "gpt-4o-mini"
        self.apiKey = ProcessInfo.processInfo.environment["QUICKNOTE_API_KEY"]
        if let envBase = ProcessInfo.processInfo.environment["QUICKNOTE_API_BASE"] {
            self.baseURL = envBase
        }
        if let envModel = ProcessInfo.processInfo.environment["QUICKNOTE_MODEL"] {
            self.model = envModel
        }
        loadFromConfig()
    }

    func configure(apiKey: String, baseURL: String? = nil, model: String? = nil) {
        self.apiKey = apiKey
        if let b = baseURL, !b.isEmpty { self.baseURL = b }
        if let m = model, !m.isEmpty { self.model = m }
        saveToConfig()
    }

    // MARK: - Analyze Task

    struct TaskAnalysis {
        let priority: TaskPriority
        let suggestion: String
    }

    func analyzeTask(_ title: String, completion: @escaping (TaskAnalysis) -> Void) {
        if isEnabled {
            analyzeWithAI(title, completion: completion)
        } else {
            completion(analyzeLocally(title))
        }
    }

    // MARK: - Local Analysis (keyword-based fallback)

    private func analyzeLocally(_ title: String) -> TaskAnalysis {
        let lower = title.lowercased()

        let urgentKeywords = ["紧急", "urgent", "asap", "立刻", "马上", "crash", "宕机", "down", "故障", "p0", "线上", "生产环境", "hotfix"]
        let highKeywords = ["重要", "important", "bug", "修复", "fix", "deadline", "截止", "今天", "today", "客户", "上线", "发布", "release", "p1"]
        let lowKeywords = ["优化", "refactor", "重构", "文档", "doc", "学习", "了解", "调研", "research", "以后", "有空", "nice to have", "清理"]

        if urgentKeywords.contains(where: { lower.contains($0) }) {
            return TaskAnalysis(priority: .urgent, suggestion: "检测到紧急关键词，建议立即处理。放下手头其他工作，专注解决此问题。")
        } else if highKeywords.contains(where: { lower.contains($0) }) {
            return TaskAnalysis(priority: .high, suggestion: "此任务优先级较高，建议今天内完成。可以先拆分子任务再逐步执行。")
        } else if lowKeywords.contains(where: { lower.contains($0) }) {
            return TaskAnalysis(priority: .low, suggestion: "非紧急任务，可以安排在空闲时间处理。建议先完成优先级更高的工作。")
        } else {
            return TaskAnalysis(priority: .medium, suggestion: "普通优先级任务。建议评估所需时间后合理安排到日程中。")
        }
    }

    // MARK: - AI Analysis (OpenAI-compatible API)

    private func analyzeWithAI(_ title: String, completion: @escaping (TaskAnalysis) -> Void) {
        guard let apiKey = apiKey else {
            completion(analyzeLocally(title))
            return
        }

        // Normalize base URL: strip trailing slash
        let base = baseURL.hasSuffix("/") ? String(baseURL.dropLast()) : baseURL
        guard let url = URL(string: "\(base)/chat/completions") else {
            completion(analyzeLocally(title))
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 15

        let systemPrompt = """
        你是一个任务优先级分析助手。用户会给你一个任务描述，你需要分析并返回JSON。
        只返回JSON，不要其他内容。格式:
        {"priority": "urgent|high|medium|low", "suggestion": "具体的执行建议，50字以内"}

        判断标准:
        - urgent: 线上故障、安全漏洞、阻塞他人工作、数据丢失风险
        - high: 有明确截止日期、影响用户体验的bug、即将发布的功能、客户反馈
        - medium: 常规开发任务、一般优化、新功能开发
        - low: 技术调研、文档完善、代码重构、学习研究
        """

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 200,
            "temperature": 0.3,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": "任务: \(title)"]
            ]
        ]

        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        session.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }

            guard let data = data, error == nil,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let choices = json["choices"] as? [[String: Any]],
                  let message = choices.first?["message"] as? [String: Any],
                  let content = message["content"] as? String
            else {
                DispatchQueue.main.async { completion(self.analyzeLocally(title)) }
                return
            }

            // Try to extract JSON from response (may have markdown code fences)
            let cleaned = self.extractJSON(from: content)

            if let jsonData = cleaned.data(using: .utf8),
               let result = try? JSONSerialization.jsonObject(with: jsonData) as? [String: String],
               let priorityStr = result["priority"],
               let suggestion = result["suggestion"] {
                let priority: TaskPriority
                switch priorityStr {
                case "urgent": priority = .urgent
                case "high": priority = .high
                case "low": priority = .low
                default: priority = .medium
                }
                DispatchQueue.main.async {
                    completion(TaskAnalysis(priority: priority, suggestion: suggestion))
                }
            } else {
                DispatchQueue.main.async { completion(self.analyzeLocally(title)) }
            }
        }.resume()
    }

    /// Extract JSON from a string that may be wrapped in markdown code fences
    private func extractJSON(from text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        // Remove ```json ... ``` or ``` ... ```
        if trimmed.hasPrefix("```") {
            let lines = trimmed.components(separatedBy: "\n")
            let inner = lines.dropFirst().dropLast().joined(separator: "\n")
            return inner.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return trimmed
    }

    // MARK: - Config Persistence

    private var configURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport.appendingPathComponent("QuickNote/ai_config.json")
    }

    private func loadFromConfig() {
        guard let data = try? Data(contentsOf: configURL),
              let config = try? JSONSerialization.jsonObject(with: data) as? [String: String] else { return }
        if let key = config["api_key"], !key.isEmpty { self.apiKey = key }
        if let base = config["base_url"], !base.isEmpty { self.baseURL = base }
        if let m = config["model"], !m.isEmpty { self.model = m }
    }

    private func saveToConfig() {
        let config: [String: String] = [
            "api_key": apiKey ?? "",
            "base_url": baseURL,
            "model": model
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: config, options: .prettyPrinted) else { return }
        try? data.write(to: configURL, options: .atomic)
    }
}
