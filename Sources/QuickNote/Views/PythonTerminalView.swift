import SwiftUI

struct PythonTerminalView: View {
    @ObservedObject var viewModel: PythonTerminalViewModel

    var body: some View {
        VStack(spacing: 0) {
            toolbar
            Divider()
            outputArea
            Divider()
            inputBar
        }
        .frame(width: 600, height: 420)
        .background(.ultraThinMaterial)
    }

    // MARK: - Toolbar

    private var toolbar: some View {
        HStack(spacing: 10) {
            Image(systemName: "apple.terminal")
                .font(.title3)
                .foregroundStyle(.green)

            Text("Python 终端")
                .font(.system(size: 13, weight: .semibold))

            Spacer()

            // Status indicator
            Circle()
                .fill(viewModel.isRunning ? .green : .red)
                .frame(width: 8, height: 8)
            Text(viewModel.isRunning ? "运行中" : "已停止")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)

            Button(action: { viewModel.interrupt() }) {
                Image(systemName: "stop.circle")
                    .font(.system(size: 14))
                    .foregroundStyle(.orange)
            }
            .buttonStyle(.plain)
            .help("中断执行 (SIGINT)")
            .disabled(!viewModel.isRunning)

            Button(action: { viewModel.clearOutput() }) {
                Image(systemName: "trash.circle")
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("清空输出")

            Button(action: {
                viewModel.stopSession()
                viewModel.startSession()
            }) {
                Image(systemName: "arrow.clockwise.circle")
                    .font(.system(size: 14))
                    .foregroundStyle(.blue)
            }
            .buttonStyle(.plain)
            .help("重启 Python")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    // MARK: - Output

    private var outputArea: some View {
        ScrollViewReader { proxy in
            ScrollView {
                Text(viewModel.output)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(.primary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .id("output-bottom")
            }
            .frame(maxHeight: .infinity)
            .background(Color.black.opacity(0.15))
            .onChange(of: viewModel.output) { _ in
                withAnimation(.easeOut(duration: 0.1)) {
                    proxy.scrollTo("output-bottom", anchor: .bottom)
                }
            }
        }
    }

    // MARK: - Input

    private var inputBar: some View {
        HStack(spacing: 8) {
            Text(">>>")
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundStyle(.green)

            PythonInputField(
                text: $viewModel.input,
                onSubmit: { viewModel.sendInput() },
                onArrowUp: { viewModel.navigateHistory(direction: 1) },
                onArrowDown: { viewModel.navigateHistory(direction: -1) }
            )
            .font(.system(size: 12, design: .monospaced))

            Button(action: { viewModel.sendInput() }) {
                Image(systemName: "return")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.green)
            }
            .buttonStyle(.plain)
            .disabled(viewModel.input.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}

// MARK: - Custom Input Field (supports arrow key history)

struct PythonInputField: NSViewRepresentable {
    @Binding var text: String
    var onSubmit: () -> Void
    var onArrowUp: () -> Void
    var onArrowDown: () -> Void

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField()
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
        field.placeholderString = "输入 Python 代码..."
        field.delegate = context.coordinator
        return field
    }

    func updateNSView(_ nsView: NSTextField, context: Context) {
        if nsView.stringValue != text {
            nsView.stringValue = text
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, NSTextFieldDelegate {
        let parent: PythonInputField

        init(_ parent: PythonInputField) {
            self.parent = parent
        }

        func controlTextDidChange(_ obj: Notification) {
            guard let field = obj.object as? NSTextField else { return }
            parent.text = field.stringValue
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            if commandSelector == #selector(NSResponder.insertNewline(_:)) {
                parent.onSubmit()
                return true
            }
            if commandSelector == #selector(NSResponder.moveUp(_:)) {
                parent.onArrowUp()
                return true
            }
            if commandSelector == #selector(NSResponder.moveDown(_:)) {
                parent.onArrowDown()
                return true
            }
            return false
        }
    }
}
