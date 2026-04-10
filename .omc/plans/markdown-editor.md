# Implementation Plan: Full Markdown Editor for QuickNote

**Status:** Ready for implementation
**Priority:** High (core feature enhancement)
**Effort Estimate:** 2-3 days
**Risk Level:** Medium

---

## Executive Summary

Add native markdown editing and rendering to QuickNote's note-taking panel. Users can write notes in markdown with a toolbar for common formatting operations (bold, italic, code blocks, headings, lists, links). Notes display rendered markdown in the list view and detail editor.

This improves the note experience for developers who naturally think in markdown and want their notes to support code blocks, syntax highlighting, and structured formatting.

---

## Requirements Summary

### Functional Requirements

1. **Markdown Editor Component**
   - Rich text editor supporting CommonMark + GFM (GitHub Flavored Markdown)
   - Toolbar with buttons: Bold, Italic, Code Inline, Code Block, Heading, Bullet List, Numbered List, Link
   - Syntax highlighting for code blocks with language auto-detection

2. **Markdown Rendering in List View**
   - Note previews in the note list show rendered markdown (not raw source)
   - Truncate to 1-2 lines, strip formatting for space

3. **Storage Compatibility**
   - Store markdown source in `QuickNoteItem.content` (no schema change)
   - No data loss for existing notes; existing plain text becomes markdown source

4. **Editor Modes**
   - **View Mode:** Display rendered markdown in note list
   - **Edit Mode:** Full markdown editor with toolbar in `AddItemView`

5. **Rich Note Types**
   - All three note types (`note`, `snippet`, `command`) support markdown
   - Snippets and commands get syntax highlighting

---

## Acceptance Criteria

### Must Have (v1)

- [ ] Editor loads markdown source and saves correctly
- [ ] Toolbar buttons insert correct markdown syntax
- [ ] Note previews display rendered markdown (not source)
- [ ] Existing plain-text notes load without issues
- [ ] Syntax highlighting works for code blocks
- [ ] Support headers, bold, italic, code, lists, links
- [ ] Round-trip: save markdown → reload → display correctly
- [ ] No data loss or schema changes

### Nice to Have (v2+)

- [ ] Preview pane (split-view editor)
- [ ] Markdown tables editing (GFM)
- [ ] Keyboard shortcuts (Cmd+B, Cmd+I)
- [ ] Image embedding
- [ ] Export markdown to file

---

## Implementation Strategy

### Library Selection

**MarkdownUI** (https://github.com/gonzalezreal/MarkdownUI)
- Swift-native, built for SwiftUI
- Supports CommonMark + GFM
- Customizable syntax highlighting
- Active maintenance, MIT license
- Perfect fit for floating panel constraints

### Architecture Changes

1. **Dependency Management**
   - Add MarkdownUI to `Package.swift`

2. **View Layer (New Components)**
   - **MarkdownEditorView** — Editor + toolbar
   - **MarkdownPreviewView** — Render component for list
   - Update `AddItemView` to use `MarkdownEditorView`
   - Update `ItemRowView` to use `MarkdownPreviewView`

3. **Model Layer** — No changes (store markdown source in `content`)

### File Structure

```
Sources/QuickNote/
├── Views/
│   ├── ItemRowView.swift         (update preview)
│   ├── AddItemView.swift         (use MarkdownEditorView)
│   ├── MarkdownEditorView.swift  (NEW)
│   └── MarkdownPreviewView.swift (NEW)
```

---

## Implementation Steps

### Phase 1: Library Integration (2 hours)

**Step 1.1:** Update `Package.swift` with MarkdownUI dependency

**Step 1.2:** Create `MarkdownPreviewView` component
- Renders markdown source as formatted text
- Truncates to 1 line for list previews
- Fallback to plain text on parse failure

**Step 1.3:** Test with sample markdown strings

### Phase 2: Editor Component (4 hours)

**Step 2.1:** Create `MarkdownEditorView`
- TextEditor + toolbar
- Buttons: Bold, Italic, Code, Code Block, Heading, Lists, Link

**Step 2.2:** Implement toolbar actions
- Capture selection
- Insert markdown syntax
- Move cursor appropriately

**Step 2.3:** Optional preview pane (split-view)

### Phase 3: Integration (3 hours)

**Step 3.1:** Replace `TextEditor` in `AddItemView` with `MarkdownEditorView`

**Step 3.2:** Replace text display in `ItemRowView` with `MarkdownPreviewView`

**Step 3.3:** Round-trip testing
- Create → save → reload → verify correct

### Phase 4: Polish & Testing (2 hours)

**Step 4.1:** Edge cases
- Empty notes
- Very long markdown
- Malformed markdown

**Step 4.2:** UI/UX polish
- Toolbar sizing and spacing
- Hover states
- Frame responsiveness

**Step 4.3:** Performance testing
- Large notes (10KB+) should edit smoothly
- 50+ notes in list should scroll without lag

**Step 4.4:** Accessibility
- Toolbar button labels
- Color + visual cues for state

---

## Risk Mitigation

| Risk | Probability | Impact | Mitigation |
|------|---|---|---|
| **MarkdownUI breaking change** | Low | Medium | Pin to stable version; have fallback |
| **Preview rendering lag** | Low | High | Lazy-load; cap preview size; bg thread |
| **Toolbar doesn't fit panel** | Medium | Low | Wrap to multiple rows; icon-only buttons |
| **Data loss on save** | Very Low | Critical | Round-trip testing before ship |
| **Markdown edge cases** | Medium | Low | Comprehensive fallback-to-plain-text |
| **Panel frame constraints** | Medium | Low | Test in 520×460px; use ScrollView |

---

## Verification Steps

1. **Toolbar Buttons** — Each inserts correct syntax, selection handling works
2. **Markdown Rendering** — Headers, bold, italic, code, lists, links display correctly
3. **Data Integrity** — Markdown source round-trips (save → load → edit → save)
4. **List View** — Previews display rendered markdown, truncation works
5. **Editor View** — Typing, saving, reloading work smoothly
6. **Cross-Feature** — Snippets with code, commands, search, filters all work
7. **Performance** — Large notes, 50+ items in list, responsive scrolling

---

## Timeline

| Phase | Duration | Cumulative |
|-------|----------|-----------|
| Library Integration | 2h | 2h |
| Editor Component | 4h | 6h |
| Integration | 3h | 9h |
| Polish & Testing | 2h | 11h |
| **Total with buffer** | **~14h** | **2 days** |

---

## Decision Record (ADR)

### Decision
Implement full markdown editor with toolbar using MarkdownUI library.

### Why
- **Maximum value per effort:** Library-based approach ships in 2 days
- **Zero schema impact:** Store markdown source in existing `content` field
- **Developer ergonomics:** Markdown is natural for developers; syntax highlighting is critical
- **Foundation for future:** Enables export, sync, and external integrations

### Alternatives Considered
1. Read-only markdown rendering — rejected, doesn't improve authoring
2. Native SwiftUI markdown — rejected, limited GFM, no syntax highlighting
3. Custom NSTextView — rejected, 2-3 weeks vs. 2 days
4. Defer markdown, refactor storage first — rejected, user priority is note experience

### Consequences
- **Positive:** Notes become significantly more useful; developers see immediate value
- **Positive:** Foundation for future markdown features
- **Negative:** One new external dependency (MarkdownUI)
- **Negative:** Maintenance burden for library updates

### Follow-Ups (v1.1+)
- [ ] Preview pane (split-view)
- [ ] Keyboard shortcuts (Cmd+B, Cmd+I)
- [ ] Export markdown to file
- [ ] Markdown tables (GFM)
- [ ] Dark mode refinement
