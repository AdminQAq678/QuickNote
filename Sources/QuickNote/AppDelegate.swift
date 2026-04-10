import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var panel: FloatingPanel!
    private var pythonPanel: FloatingPanel!
    private var taskPanel: FloatingPanel!
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private let viewModel = QuickNoteViewModel()
    private let pythonVM = PythonTerminalViewModel()
    private let taskVM = TaskViewModel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        setupPanel()
        setupPythonPanel()
        setupTaskPanel()
        setupHotkey()
    }

    // MARK: - Status Bar

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "note.text", accessibilityDescription: "QuickNote")
            button.action = #selector(togglePanel)
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
    }

    @objc private func togglePanel(_ sender: NSStatusBarButton? = nil) {
        if let event = NSApp.currentEvent, event.type == .rightMouseUp {
            showContextMenu()
            return
        }
        togglePanelVisibility()
    }

    private func showContextMenu() {
        let menu = NSMenu()
        menu.addItem(withTitle: "笔记面板  ⌥Space", action: #selector(menuToggleNotes), keyEquivalent: "")
        menu.addItem(withTitle: "Python 终端  ⌥P", action: #selector(menuTogglePython), keyEquivalent: "")
        menu.addItem(withTitle: "任务管理  ⌥T", action: #selector(menuToggleTasks), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "退出", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        for item in menu.items { item.target = self }
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func menuToggleNotes() { togglePanelVisibility() }
    @objc private func menuTogglePython() { togglePythonPanel() }
    @objc private func menuToggleTasks() { toggleTaskPanel() }

    // MARK: - Panel

    private func setupPanel() {
        let contentRect = NSRect(x: 0, y: 0, width: 520, height: 460)
        panel = FloatingPanel(contentRect: contentRect)

        let contentView = ContentView()
            .environmentObject(viewModel)

        panel.contentView = NSHostingView(rootView: contentView)
    }

    private func togglePanelVisibility() {
        if panel.isVisible {
            panel.orderOut(nil)
        } else {
            panel.positionAtTopCenter()
            panel.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    // MARK: - Python Terminal Panel

    private func setupPythonPanel() {
        let contentRect = NSRect(x: 0, y: 0, width: 600, height: 420)
        pythonPanel = FloatingPanel(contentRect: contentRect)

        let terminalView = PythonTerminalView(viewModel: pythonVM)
        pythonPanel.contentView = NSHostingView(rootView: terminalView)
    }

    private func togglePythonPanel() {
        if pythonPanel.isVisible {
            pythonPanel.orderOut(nil)
        } else {
            pythonPanel.positionAtTopCenter()
            pythonPanel.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            if !pythonVM.isRunning {
                pythonVM.startSession()
            }
        }
    }

    // MARK: - Task Panel

    private func setupTaskPanel() {
        let contentRect = NSRect(x: 0, y: 0, width: 540, height: 480)
        taskPanel = FloatingPanel(contentRect: contentRect)
        let taskView = TaskView(viewModel: taskVM)
        taskPanel.contentView = NSHostingView(rootView: taskView)
    }

    private func toggleTaskPanel() {
        if taskPanel.isVisible {
            taskPanel.orderOut(nil)
        } else {
            taskPanel.positionAtTopCenter()
            taskPanel.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    // MARK: - Global Hotkey (⌥ + Space)

    private func setupHotkey() {
        // Global monitor: works when app is not focused
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleHotkey(event)
        }
        // Local monitor: works when app is focused
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if self?.handleHotkey(event) == true {
                return nil // consume the event
            }
            return event
        }
    }

    @discardableResult
    private func handleHotkey(_ event: NSEvent) -> Bool {
        // ⌥ + Space → 笔记面板
        if event.modifierFlags.contains(.option) && event.keyCode == 49 {
            DispatchQueue.main.async { [weak self] in
                self?.togglePanelVisibility()
            }
            return true
        }
        // ⌥ + P → Python 终端 (keyCode 35 = P)
        if event.modifierFlags.contains(.option) && event.keyCode == 35 {
            DispatchQueue.main.async { [weak self] in
                self?.togglePythonPanel()
            }
            return true
        }
        // ⌥ + T → 任务管理 (keyCode 17 = T)
        if event.modifierFlags.contains(.option) && event.keyCode == 17 {
            DispatchQueue.main.async { [weak self] in
                self?.toggleTaskPanel()
            }
            return true
        }
        // Escape to close visible panels
        if event.keyCode == 53 {
            if taskPanel.isVisible {
                DispatchQueue.main.async { [weak self] in self?.taskPanel.orderOut(nil) }
                return true
            }
            if pythonPanel.isVisible {
                DispatchQueue.main.async { [weak self] in self?.pythonPanel.orderOut(nil) }
                return true
            }
            if panel.isVisible {
                DispatchQueue.main.async { [weak self] in self?.panel.orderOut(nil) }
                return true
            }
        }
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        pythonVM.stopSession()
        if let globalMonitor = globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
        }
        if let localMonitor = localMonitor {
            NSEvent.removeMonitor(localMonitor)
        }
    }
}
