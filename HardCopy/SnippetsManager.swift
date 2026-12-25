//
//  SnippetsManager.swift
//  HardCopy
//
//  Created by Rohan Singh on 3/27/25.
//


import Foundation

class SnippetsManager: ObservableObject {
    @Published private(set) var snippets: [Snippet] = []

    private let fileName = TestMode.snippetsFileName

    init() {
        if TestMode.isActive {
            try? FileManager.default.removeItem(at: getFileURL())
        }
        loadSnippets()
    }

    func addSnippet(_ snippet: Snippet) {
        snippets.append(snippet)
        saveSnippets()
    }
    
    func updateSnippet(_ snippet: Snippet) {
        guard let index = snippets.firstIndex(where: { $0.id == snippet.id }) else { return }
        snippets[index] = snippet
        saveSnippets()
    }

    func deleteSnippet(_ snippet: Snippet) {
        snippets.removeAll { $0.id == snippet.id }
        saveSnippets()
    }

    private func getFileURL() -> URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return documents.appendingPathComponent(fileName)
    }

    private func saveSnippets() {
        do {
            let data = try JSONEncoder().encode(snippets)
            try data.write(to: getFileURL(), options: .atomic)
        } catch {
            print("❌ Failed to save snippets: \(error)")
        }
    }

    private func loadSnippets() {
        let url = getFileURL()
        guard FileManager.default.fileExists(atPath: url.path) else { return }

        do {
            let data = try Data(contentsOf: url)
            snippets = try JSONDecoder().decode([Snippet].self, from: data)
        } catch {
            print("❌ Failed to load snippets: \(error)")
        }
    }
}
