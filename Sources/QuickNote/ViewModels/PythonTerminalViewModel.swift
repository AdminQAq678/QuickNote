import AppKit
import Foundation

final class PythonTerminalViewModel: ObservableObject {
    @Published var output: String = ""
    @Published var input: String = ""
    @Published var isRunning: Bool = false
    @Published var history: [String] = []
    @Published var historyIndex: Int = -1

    private var process: Process?
    private var inputPipe: Pipe?
    private var pythonPath: String = "python3"

    init() {
        detectPython()
        startSession()
    }

    private func detectPython() {
        // Find python3 in common locations
        let candidates = [
            "/usr/bin/python3",
            "/usr/local/bin/python3",
            "/opt/homebrew/bin/python3",
        ]
        for path in candidates {
            if FileManager.default.isExecutableFile(atPath: path) {
                pythonPath = path
                return
            }
        }
        // fallback: rely on PATH
        pythonPath = "/usr/bin/env"
    }

    func startSession() {
        stopSession()

        let proc = Process()
        let inPipe = Pipe()
        let outPipe = Pipe()
        let errPipe = Pipe()

        if pythonPath == "/usr/bin/env" {
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/env")
            proc.arguments = ["python3", "-u", "-i"]
        } else {
            proc.executableURL = URL(fileURLWithPath: pythonPath)
            proc.arguments = ["-u", "-i"]
        }

        proc.environment = ProcessInfo.processInfo.environment
        proc.standardInput = inPipe
        proc.standardOutput = outPipe
        proc.standardError = errPipe

        self.inputPipe = inPipe
        self.process = proc

        // Read stdout
        outPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let str = String(data: data, encoding: .utf8) else { return }
            DispatchQueue.main.async {
                self?.output += str
                self?.trimOutputIfNeeded()
            }
        }

        // Read stderr (Python REPL prompts come through stderr)
        errPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let str = String(data: data, encoding: .utf8) else { return }
            DispatchQueue.main.async {
                self?.output += str
                self?.trimOutputIfNeeded()
            }
        }

        proc.terminationHandler = { [weak self] _ in
            DispatchQueue.main.async {
                self?.isRunning = false
                self?.output += "\n[进程已结束]\n"
            }
        }

        do {
            try proc.run()
            isRunning = true
            output = ""
        } catch {
            output = "[错误] 无法启动 Python: \(error.localizedDescription)\n"
            isRunning = false
        }
    }

    func sendInput() {
        let text = input.trimmingCharacters(in: .newlines)
        guard !text.isEmpty, isRunning else { return }

        // Save to history
        if history.last != text {
            history.append(text)
        }
        historyIndex = -1

        output += ">>> \(text)\n"
        input = ""

        let data = (text + "\n").data(using: .utf8)!
        inputPipe?.fileHandleForWriting.write(data)
    }

    func navigateHistory(direction: Int) {
        guard !history.isEmpty else { return }
        if historyIndex == -1 {
            if direction == 1 { // up
                historyIndex = history.count - 1
            } else {
                return
            }
        } else {
            historyIndex += (direction == 1 ? -1 : 1)
        }
        historyIndex = max(0, min(history.count - 1, historyIndex))
        input = history[historyIndex]
    }

    func interrupt() {
        guard let proc = process, proc.isRunning else { return }
        proc.interrupt() // sends SIGINT
    }

    func clearOutput() {
        output = ""
    }

    func stopSession() {
        if let proc = process, proc.isRunning {
            proc.terminate()
        }
        process = nil
        inputPipe = nil
        isRunning = false
    }

    private func trimOutputIfNeeded() {
        // Keep output buffer reasonable (last ~50KB)
        if output.count > 50_000 {
            let startIndex = output.index(output.endIndex, offsetBy: -40_000)
            output = "...\n" + String(output[startIndex...])
        }
    }

    deinit {
        stopSession()
    }
}
