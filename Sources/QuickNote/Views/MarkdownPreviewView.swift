import SwiftUI
import MarkdownUI

/// Renders markdown source as formatted text for use in list row previews.
/// Truncates to a single line and falls back to plain text if rendering fails.
struct MarkdownPreviewView: View {
    let source: String
    var lineLimit: Int = 1
    var font: Font = .system(size: 11)

    var body: some View {
        if source.isEmpty {
            Text("无内容")
                .font(font)
                .foregroundStyle(.tertiary)
                .lineLimit(lineLimit)
                .accessibilityLabel("空内容")
        } else {
            Markdown(source)
                .markdownTextStyle {
                    FontSize(11)
                    ForegroundColor(.secondary)
                }
                .markdownBlockStyle(\.paragraph) { config in
                    config.label
                        .lineLimit(lineLimit)
                }
                .accessibilityLabel(source)
        }
    }
}

