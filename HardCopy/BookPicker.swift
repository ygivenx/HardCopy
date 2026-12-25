import SwiftUI

struct BookPicker: View {
    @ObservedObject var shelf: BookShelf
    @Environment(\.dismiss) private var dismiss
    @State private var newTitle = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        TextField("New book title", text: $newTitle)
                            .submitLabel(.done)
                            .onSubmit(addBook)
                        Button("Add", action: addBook)
                            .fontWeight(.semibold)
                            .disabled(trimmedTitle.isEmpty)
                    }
                }

                Section {
                    ForEach(shelf.books + [""], id: \.self) { book in
                        Button {
                            choose(book)
                        } label: {
                            HStack {
                                Text(book.isEmpty ? "No book" : book)
                                Spacer()
                                if book == shelf.current {
                                    Image(systemName: "checkmark")
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .accessibilityAddTraits(book == shelf.current ? .isSelected : [])
                    }
                } footer: {
                    Text("Every scan goes here until you change it.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.screen)
            .navigationTitle("What are you reading?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .tint(.primary)
        .presentationDetents([.medium, .large])
    }

    private var trimmedTitle: String {
        newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func addBook() {
        guard !trimmedTitle.isEmpty else { return }
        choose(trimmedTitle)
    }

    private func choose(_ book: String) {
        shelf.choose(book)
        dismiss()
    }
}
