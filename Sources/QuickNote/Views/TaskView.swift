import SwiftUI

struct TaskView: View {
    @ObservedObject var viewModel: TaskViewModel

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Divider()
            quickAddBar
            Divider()
            taskList
            Divider()
            statusBar
        }
        .frame(width: 540, height: 480)
        .background(.ultraThinMaterial)
        .sheet(isPresented: $viewModel.showSettings) {
            settingsSheet
        }
    }

    // MARK: - Toolbar

    private var toolbar: some View {
        HStack(spacing: 10) {
            Image(systemName: "checklist")
                .font(.title3)
                .foregroundStyle(.orange)

            Text("任务管理")
                .font(.system(size: 13, weight: .semibold))

            if viewModel.isAIEnabled {
                Label("AI", systemImage: "brain")
                    .font(.system(size: 10, weight: .medium))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.green.opacity(0.15), in: Capsule())
                    .foregroundStyle(.green)
            }

            Spacer()

            Button(action: { viewModel.showCompleted.toggle() }) {
                Image(systemName: viewModel.showCompleted ? "eye.fill" : "eye.slash")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help(viewModel.showCompleted ? "隐藏已完成" : "显示已完成")

            if viewModel.tasks.contains(where: { $0.isCompleted }) {
                Button(action: { viewModel.clearCompleted() }) {
                    Image(systemName: "xmark.bin")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("清除已完成任务")
            }

            Button(action: { viewModel.showSettings = true }) {
                Image(systemName: "gearshape")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("设置 API Key")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    // MARK: - Quick Add

    private var quickAddBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "plus.circle.fill")
                .font(.system(size: 16))
                .foregroundStyle(.orange)

            TextField("输入任务描述，回车添加 (AI 自动分析优先级)...", text: $viewModel.newTaskText)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .onSubmit { viewModel.addTask() }

            if viewModel.isAnalyzing {
                ProgressView()
                    .controlSize(.small)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    // MARK: - Task List

    private var taskList: some View {
        Group {
            if viewModel.sortedTasks.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "tray")
                        .font(.system(size: 36))
                        .foregroundStyle(.tertiary)
                    Text("暂无任务")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("输入任务描述后回车，AI 会自动分析优先级")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(viewModel.sortedTasks) { task in
                            TaskRowView(task: task, viewModel: viewModel)
                        }
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 10)
                }
            }
        }
        .frame(maxHeight: .infinity)
    }

    // MARK: - Status Bar

    private var statusBar: some View {
        HStack(spacing: 16) {
            let s = viewModel.stats
            Label("\(s.total) 待办", systemImage: "list.bullet")
            Label("\(s.completed) 已完成", systemImage: "checkmark.circle")
            if s.urgent > 0 {
                Label("\(s.urgent) 紧急/高", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
            }
            Spacer()
            Text(viewModel.isAIEnabled ? "AI 优先级分析已开启" : "关键词分析 (设置API Key启用AI)")
                .foregroundStyle(.tertiary)
        }
        .font(.system(size: 10))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
    }

    // MARK: - Settings Sheet

    private var settingsSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("AI 设置")
                .font(.headline)

            Text("支持 OpenAI 兼容协议 (OpenAI / DeepSeek / Ollama / vLLM / LM Studio 等)")
                .font(.caption)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 8) {
                Text("API Base URL")
                    .font(.caption).foregroundStyle(.secondary)
                TextField(AIService.shared.currentBaseURL, text: $viewModel.baseURLInput)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12, design: .monospaced))

                Text("模型名称")
                    .font(.caption).foregroundStyle(.secondary)
                TextField(AIService.shared.currentModel, text: $viewModel.modelInput)
                    .textFieldStyle(.roundedBorder)
                    .font(.system(size: 12, design: .monospaced))

                Text("API Key")
                    .font(.caption).foregroundStyle(.secondary)
                SecureField("sk-...", text: $viewModel.apiKeyInput)
                    .textFieldStyle(.roundedBorder)
            }

            if viewModel.isAIEnabled {
                HStack(spacing: 4) {
                    Label("AI 已启用", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("·")
                    Text(AIService.shared.currentModel)
                        .foregroundStyle(.secondary)
                }
                .font(.caption)
            }

            Text("环境变量: QUICKNOTE_API_KEY / QUICKNOTE_API_BASE / QUICKNOTE_MODEL")
                .font(.caption2)
                .foregroundStyle(.tertiary)

            HStack {
                Spacer()
                Button("关闭") { viewModel.showSettings = false }
                Button("保存") { viewModel.configureAI() }
                    .disabled(viewModel.apiKeyInput.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 440)
    }
}

// MARK: - Task Row

struct TaskRowView: View {
    let task: TaskItem
    @ObservedObject var viewModel: TaskViewModel
    @State private var isHovering = false
    @State private var showSuggestion = false

    private var priorityColor: Color {
        switch task.priority {
        case .urgent: return .red
        case .high: return .orange
        case .medium: return .blue
        case .low: return .gray
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            mainRow
            if showSuggestion, let suggestion = task.aiSuggestion {
                suggestionRow(suggestion)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isHovering ? Color.primary.opacity(0.05) : Color.clear)
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) { isHovering = hovering }
        }
    }

    private var mainRow: some View {
        HStack(spacing: 10) {
            // Complete toggle
            Button(action: { viewModel.toggleComplete(task) }) {
                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 16))
                    .foregroundStyle(task.isCompleted ? .green : .secondary)
            }
            .buttonStyle(.plain)

            // Priority indicator
            Image(systemName: task.priority.icon)
                .font(.system(size: 12))
                .foregroundStyle(priorityColor)

            // Title
            Text(task.title)
                .font(.system(size: 13))
                .strikethrough(task.isCompleted)
                .foregroundStyle(task.isCompleted ? .secondary : .primary)
                .lineLimit(2)

            Spacer()

            if isHovering && !task.isCompleted {
                // Priority quick-change
                Menu {
                    ForEach(TaskPriority.allCases, id: \.self) { p in
                        Button(action: { viewModel.updatePriority(task, to: p) }) {
                            Label(p.label, systemImage: p.icon)
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down.circle")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
                .menuStyle(.borderlessButton)
                .frame(width: 20)

                // Show suggestion
                if task.aiSuggestion != nil {
                    Button(action: { withAnimation { showSuggestion.toggle() } }) {
                        Image(systemName: "lightbulb.circle")
                            .font(.system(size: 13))
                            .foregroundStyle(.yellow)
                    }
                    .buttonStyle(.plain)
                    .help("查看建议")
                }

                Button(action: { viewModel.deleteTask(id: task.id) }) {
                    Image(systemName: "trash")
                        .font(.system(size: 13))
                        .foregroundStyle(.red.opacity(0.7))
                }
                .buttonStyle(.plain)
            } else {
                // Priority badge
                Text(task.priority.label)
                    .font(.system(size: 10, weight: .medium))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(priorityColor.opacity(0.12), in: Capsule())
                    .foregroundStyle(priorityColor)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }

    private func suggestionRow(_ suggestion: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "lightbulb.fill")
                .font(.system(size: 10))
                .foregroundStyle(.yellow)
            Text(suggestion)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 46)
        .padding(.bottom, 8)
        .transition(.opacity.combined(with: .move(edge: .top)))
    }
}
