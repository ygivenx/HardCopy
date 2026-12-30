import Foundation

/// The book being read, kept until it's changed, and the books used before it.
class BookShelf: ObservableObject {
    /// Empty when no book is set.
    @Published private(set) var current: String
    /// Most recently used first.
    @Published private(set) var books: [String]

    private let defaults: UserDefaults

    init(defaults: UserDefaults = TestMode.defaults) {
        self.defaults = defaults
        current = defaults.string(forKey: "currentBook") ?? ""
        books = defaults.stringArray(forKey: "sourceHistory") ?? []
    }

    func choose(_ title: String) {
        current = title.trimmingCharacters(in: .whitespacesAndNewlines)
        defaults.set(current, forKey: "currentBook")

        guard !current.isEmpty else { return }
        books = Array(([current] + books.filter { $0 != current }).prefix(30))
        defaults.set(books, forKey: "sourceHistory")
    }
}
