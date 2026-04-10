import SwiftUI
import MarkdownUI

/// A markdown editor with a formatting toolbar.
/// Wraps selected text with markdown syntax, or inserts a placeholder when nothing is selected.
struct MarkdownEditorView: View {
    @Binding var text: String
    var isMonospaced: Bool = false

    /// Coordinator holds NSTextView reference for selection access.
    @StateObject private var coordinator = EditorCoordinator()

    var body: some View {
        VStack(spacing: 0) {
            MarkdownToolbar(coordinator: coordinator, text: $text)
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(Color.primary.opacity(0.03))
                .overlay(
                    Rectangle()
                        .frame(height: 1)
                        .foregroundStyle(Color.primary.opacity(0.08)),
                    alignment: .bottom
                )

            MarkdownTextEditor(text: $text, isMonospaced: isMonospaced, coordinator: coordinator)
                .frame(minHeight: 80)
        }
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 6))
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.primary.opacity(0.1), lineWidth: 1)
        )
    }
}

// MARK: - Editor Coordinator

/// Holds a weak reference to the underlying NSTextView so toolbar actions can read/write selection.
final class EditorCoordinator: ObservableObject {
    weak var textView: NSTextView?
}

// MARK: - NSViewRepresentable TextEditor

private struct MarkdownTextEditor: NSViewRepresentable {
    @Binding var text: String
    var isMonospaced: Bool
    var coordinator: EditorCoordinator

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        guard let textView = scrollView.documentView as? NSTextView else { return scrollView }

        textView.isEditable = true
        textView.isRichText = false
        textView.allowsUndo = true
        textView.font = isMonospaced
            ? NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
            : NSFont.systemFont(ofSize: 12)
        textView.textContainerInset = NSSize(width: 6, height: 6)
        textView.delegate = context.coordinator
        textView.string = text

        coordinator.textView = textView
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        coordinator.textView = textView
        // Only update if content differs to avoid cursor jumps.
        if textView.string != text {
            let selectedRange = textView.selectedRange()
            textView.string = text
            // Restore selection clamped to new length.
            let newLen = (text as NSString).length
            let clampedLocation = min(selectedRange.location, newLen)
            let clampedLength = min(selectedRange.length, newLen - clampedLocation)
            textView.setSelectedRange(NSRange(location: clampedLocation, length: clampedLength))
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var text: Binding<String>

        init(text: Binding<String>) {
            self.text = text
        }

        func textDidChange(_ notification: Notification) {
            guard let tv = notification.object as? NSTextView else { return }
            text.wrappedValue = tv.string
        }
    }
}

// MARK: - Toolbar

private struct MarkdownToolbar: View {
    var coordinator: EditorCoordinator
    @Binding var text: String

    var body: some View {
        HStack(spacing: 2) {
            ToolbarButton(icon: "bold", help: "Bold") {
                insert(wrap: "**", placeholder: "bold text")
            }
            ToolbarButton(icon: "italic", help: "Italic") {
                insert(wrap: "_", placeholder: "italic text")
            }
            ToolbarButton(icon: "chevron.left.forwardslash.chevron.right", help: "Inline Code") {
                insert(wrap: "`", placeholder: "code")
            }

            Divider().frame(height: 14)

            ToolbarButton(icon: "text.alignleft", help: "Code Block") {
                insertBlock(prefix: "```\n", suffix: "\n```", placeholder: "code")
            }
            ToolbarButton(icon: "number", help: "Heading") {
                insertLinePrefix("# ", placeholder: "Heading")
            }

            Divider().frame(height: 14)

            ToolbarButton(icon: "list.bullet", help: "Bullet List") {
                insertLinePrefix("- ", placeholder: "item")
            }
            ToolbarButton(icon: "list.number", help: "Numbered List") {
                insertLinePrefix("1. ", placeholder: "item")
            }

            Divider().frame(height: 14)

            ToolbarButton(icon: "link", help: "Link") {
                insertLink()
            }

            Spacer()
        }
    }

    // MARK: Insertion helpers

    /// Wraps selected text with `wrap` on both sides, or inserts `**placeholder**` and selects the placeholder.
    private func insert(wrap: String, placeholder: String) {
        guard let tv = coordinator.textView else { return }
        let sel = tv.selectedRange()

        if sel.length > 0, let range = Range(sel, in: tv.string) {
            let selected = String(tv.string[range])
            let replacement = "\(wrap)\(selected)\(wrap)"
            replaceSelection(in: tv, with: replacement, newCursorOffset: replacement.count)
        } else {
            let snippet = "\(wrap)\(placeholder)\(wrap)"
            replaceSelection(in: tv, with: snippet, selectRange: NSRange(
                location: sel.location + wrap.count,
                length: placeholder.count
            ))
        }
    }

    /// Wraps selected text in a fenced block, or inserts a block with placeholder selected.
    private func insertBlock(prefix: String, suffix: String, placeholder: String) {
        guard let tv = coordinator.textView else { return }
        let sel = tv.selectedRange()

        if sel.length > 0, let range = Range(sel, in: tv.string) {
            let selected = String(tv.string[range])
            let replacement = "\(prefix)\(selected)\(suffix)"
            replaceSelection(in: tv, with: replacement, newCursorOffset: replacement.count)
        } else {
            let snippet = "\(prefix)\(placeholder)\(suffix)"
            replaceSelection(in: tv, with: snippet, selectRange: NSRange(
                location: sel.location + prefix.count,
                length: placeholder.count
            ))
        }
    }

    /// Prepends `linePrefix` to the current line. If text is selected, prepends to the first selected line.
    private func insertLinePrefix(_ prefix: String, placeholder: String) {
        guard let tv = coordinator.textView else { return }
        let sel = tv.selectedRange()
        let nsString = tv.string as NSString
        let lineRange = nsString.lineRange(for: NSRange(location: sel.location, length: 0))
        let lineText = nsString.substring(with: lineRange)

        if lineText.hasPrefix(prefix) {
            // Toggle off: remove prefix
            let newLine = String(lineText.dropFirst(prefix.count))
            replaceRange(in: tv, range: lineRange, with: newLine, newCursorOffset: max(0, sel.location - prefix.count))
        } else if sel.length > 0, let range = Range(sel, in: tv.string) {
            // Wrap selection in prefixed line
            let selected = String(tv.string[range])
            let replacement = "\(prefix)\(selected)"
            replaceSelection(in: tv, with: replacement, newCursorOffset: replacement.count)
        } else {
            // Insert prefix + placeholder
            let snippet = "\(prefix)\(placeholder)"
            replaceSelection(in: tv, with: snippet, selectRange: NSRange(
                location: sel.location + prefix.count,
                length: placeholder.count
            ))
        }
    }

    /// Inserts `[text](url)` with "text" selected for easy replacement, or wraps selection as link text.
    private func insertLink() {
        guard let tv = coordinator.textView else { return }
        let sel = tv.selectedRange()

        if sel.length > 0, let range = Range(sel, in: tv.string) {
            let selected = String(tv.string[range])
            let snippet = "[\(selected)](url)"
            replaceSelection(in: tv, with: snippet, selectRange: NSRange(
                location: sel.location + selected.count + 3,
                length: 3 // selects "url"
            ))
        } else {
            let snippet = "[text](url)"
            replaceSelection(in: tv, with: snippet, selectRange: NSRange(
                location: sel.location + 1,
                length: 4 // selects "text"
            ))
        }
    }

    // MARK: Low-level replacement

    private func replaceSelection(in tv: NSTextView, with replacement: String, newCursorOffset: Int) {
        let sel = tv.selectedRange()
        // Place cursor at end of inserted replacement.
        replaceRange(in: tv, range: sel, with: replacement, newCursorOffset: sel.location + replacement.count)
    }

    private func replaceSelection(in tv: NSTextView, with replacement: String, selectRange: NSRange) {
        let sel = tv.selectedRange()
        if tv.shouldChangeText(in: sel, replacementString: replacement) {
            tv.textStorage?.replaceCharacters(in: sel, with: replacement)
            tv.didChangeText()
            tv.setSelectedRange(selectRange)
            text = tv.string
        }
    }

    private func replaceRange(in tv: NSTextView, range: NSRange, with replacement: String, newCursorOffset: Int) {
        if tv.shouldChangeText(in: range, replacementString: replacement) {
            tv.textStorage?.replaceCharacters(in: range, with: replacement)
            tv.didChangeText()
            let cursor = min(newCursorOffset, (tv.string as NSString).length)
            tv.setSelectedRange(NSRange(location: cursor, length: 0))
            text = tv.string
        }
    }
}

// MARK: - Toolbar Button

private struct ToolbarButton: View {
    let icon: String
    let help: String
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .medium))
                .frame(width: 24, height: 22)
                .foregroundStyle(isHovering ? Color.primary : Color.secondary)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(isHovering ? Color.primary.opacity(0.08) : Color.clear)
                )
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
        .onHover { isHovering = $0 }
    }
}
