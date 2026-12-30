import SwiftUI

struct LibraryView: View {
    @ObservedObject var manager: SnippetsManager
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var editing: Snippet?
    @State private var copiedID: UUID?
    @State private var toast: Toast?

    var body: some View {
        let sections = LibrarySection.make(from: manager.snippets, matching: query)

        NavigationStack {
            List {
                ForEach(sections) { section in
                    Section {
                        ForEach(section.snippets) { snippet in
                            row(snippet)
                        }
                    } header: {
                        Text(section.book)
                            .font(.headline)
                            .foregroundStyle(Color.primary)
                            .textCase(nil)
                    }
                }
                .listRowBackground(Theme.screen)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Theme.screen)
            .overlay {
                if manager.snippets.isEmpty {
                    ContentUnavailableView(
                        "Nothing saved yet",
                        systemImage: "books.vertical",
                        description: Text("Passages you save will show up here.")
                    )
                } else if sections.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .navigationTitle("Library")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Passages, books, tags")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Scan") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .toast($toast)
        }
        .tint(.primary)
        .sheet(item: $editing) { snippet in
            PassageEditor(snippet: snippet, onSave: manager.updateSnippet, onDelete: { delete(snippet) })
        }
        .onChange(of: toast?.id) {
            if toast == nil { copiedID = nil }
        }
    }

    private func row(_ snippet: Snippet) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Button {
                copy(snippet)
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    Text(highlighted(snippet))
                        .font(.system(.body, design: .serif))
                        .lineSpacing(4)
                    Text(details(of: snippet))
                        .font(.footnote)
                        .foregroundStyle(Theme.mutedText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .accessibilityHint("Copies the passage")

            Button {
                editing = snippet
            } label: {
                Image(systemName: "ellipsis")
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Edit passage")
        }
        .buttonStyle(.plain)
        .padding(.vertical, 8)
        .swipeActions {
            Button("Delete", role: .destructive) { delete(snippet) }
        }
    }

    private func highlighted(_ snippet: Snippet) -> AttributedString {
        var text = AttributedString(snippet.text)
        if copiedID == snippet.id { text.backgroundColor = Theme.highlight }
        return text
    }

    private func details(of snippet: Snippet) -> String {
        ([snippet.timestamp.formatted(date: .abbreviated, time: .omitted)] + snippet.visibleTags.map(\.capitalized))
            .joined(separator: " · ")
    }

    private func copy(_ snippet: Snippet) {
        UIPasteboard.general.string = snippet.text
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        copiedID = snippet.id
        toast = Toast(message: "Copied")
    }

    private func delete(_ snippet: Snippet) {
        // The editor may have saved a change since this row was drawn
        let latest = manager.snippets.first { $0.id == snippet.id } ?? snippet
        manager.deleteSnippet(latest)
        copiedID = nil
        toast = Toast(message: "Passage deleted", undo: { manager.addSnippet(latest) })
    }
}

struct PassageEditor: View {
    @State var snippet: Snippet
    let onSave: (Snippet) -> Void
    let onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextEditor(text: $snippet.text)
                        .font(.system(.body, design: .serif))
                        .frame(minHeight: 180)
                        .accessibilityLabel("Passage text")
                }

                Section("Tags") {
                    ForEach(tags, id: \.self) { tag in
                        Toggle(tag.capitalized, isOn: Binding(
                            get: { snippet.tags.contains(tag) },
                            set: { isOn in
                                snippet.tags.removeAll { $0 == tag }
                                if isOn { snippet.tags.append(tag) }
                            }
                        ))
                        .tint(.green)
                    }
                }

                Section {
                    Button("Delete passage", role: .destructive) {
                        dismiss()
                        onDelete()
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.screen)
            .navigationTitle("Edit passage")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onSave(snippet)
                        dismiss()
                    }
                    .disabled(snippet.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .tint(.primary)
        // Swiping down would lose what was typed
        .interactiveDismissDisabled()
    }

    /// The usual tags, and any older ones that this passage has.
    private var tags: [String] {
        Snippet.availableTags + snippet.visibleTags.filter { !Snippet.availableTags.contains($0) }
    }
}
