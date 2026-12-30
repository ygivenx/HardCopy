//
//  Snippet.swift
//  HardCopy
//
//  Created by Rohan Singh on 3/27/25.
//


import Foundation

struct Snippet: Identifiable, Codable {
    static let availableTags = ["quote", "idea", "question", "reference"]

    let id: UUID
    var text: String
    let timestamp: Date
    let source: String? // Optional: e.g., book title
    var tags: [String]

    init(text: String, source: String? = nil, tags: [String] = [], timestamp: Date = Date()) {
        self.id = UUID()
        self.text = text
        self.timestamp = timestamp
        self.source = source
        self.tags = tags
    }

    var book: String {
        guard let source, !source.isEmpty else { return "No book" }
        return source
    }

    /// Earlier versions added "book-snippet" to every passage by themselves, so it says nothing.
    var visibleTags: [String] {
        tags.filter { $0 != "book-snippet" }
    }
}

/// The passages of one book, newest first.
struct LibrarySection: Identifiable {
    let book: String
    let snippets: [Snippet]
    var id: String { book }

    /// Groups passages by book, with the most recently used book first.
    static func make(from snippets: [Snippet], matching query: String = "") -> [LibrarySection] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let matches = snippets
            .filter { snippet in
                query.isEmpty || ([snippet.text, snippet.book] + snippet.visibleTags)
                    .contains { $0.localizedStandardContains(query) }
            }
            .sorted { $0.timestamp > $1.timestamp }

        var order: [String] = []
        for snippet in matches where !order.contains(snippet.book) {
            order.append(snippet.book)
        }
        return order.map { book in
            LibrarySection(book: book, snippets: matches.filter { $0.book == book })
        }
    }
}
