import SwiftUI

struct ContentView: View {
    @EnvironmentObject var viewModel: QuickNoteViewModel

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            filterBar
            Divider()
            itemList
        }
        .frame(width: 520, height: 460)
        .background(.ultraThinMaterial)
        .sheet(isPresented: $viewModel.showingAddForm) {
            AddItemView()
                .environmentObject(viewModel)
        }
        .sheet(item: $viewModel.editingItem) { item in
            AddItemView(editing: item)
                .environmentObject(viewModel)
        }
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "note.text")
                .font(.title2)
                .foregroundStyle(.secondary)

            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.tertiary)
                TextField("搜索...", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                if !viewModel.searchText.isEmpty {
                    Button(action: { viewModel.searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))

            Button(action: { viewModel.showingAddForm = true }) {
                Image(systemName: "plus.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.blue)
            }
            .buttonStyle(.plain)
            .help("添加新条目")
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 10)
    }

    // MARK: - Type Filter

    private var filterBar: some View {
        HStack(spacing: 6) {
            filterChip(label: "全部", type: nil)
            ForEach(ItemType.allCases, id: \.self) { type in
                filterChip(label: type.rawValue, type: type, icon: type.icon)
            }
            Spacer()
            Text("\(viewModel.filteredItems.count) 条")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private func filterChip(label: String, type: ItemType?, icon: String? = nil) -> some View {
        let isSelected = viewModel.selectedType == type
        return Button(action: { viewModel.selectedType = type }) {
            HStack(spacing: 3) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 10))
                }
                Text(label)
                    .font(.system(size: 11, weight: .medium))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(isSelected ? Color.accentColor.opacity(0.15) : Color.clear, in: Capsule())
            .foregroundStyle(isSelected ? .primary : .secondary)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Item List

    private var itemList: some View {
        Group {
            if viewModel.filteredItems.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(viewModel.filteredItems) { item in
                            ItemRowView(item: item)
                                .environmentObject(viewModel)
                        }
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 10)
                }
            }
        }
        .frame(maxHeight: .infinity)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 36))
                .foregroundStyle(.tertiary)
            Text(viewModel.searchText.isEmpty ? "还没有任何条目" : "没有匹配的结果")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if viewModel.searchText.isEmpty {
                Button("添加第一条") {
                    viewModel.showingAddForm = true
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
