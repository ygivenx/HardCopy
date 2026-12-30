//
//  HardCopyTests.swift
//  HardCopyTests
//
//  Created by rsingh on 3/26/25.
//

import Testing
import UIKit
@testable import ClikCopy

struct HardCopyTests {

    // MARK: Scanned pages

    @Test func joinsPrintedLines() {
        #expect(ScannedPage.join(["good manage-", "ment and good", "luck"]) == "good management and good luck")
        #expect(ScannedPage.join(["a well-", "known story"]) == "a well-known story")
        #expect(ScannedPage.join(["he paused -", "and left"]) == "he paused - and left")
    }

    @Test func splitsSentencesWithoutBreakingTitles() {
        #expect(ScannedPage.split("My dear Mr. Bennet was here. He left early! Why?")
            == ["My dear Mr. Bennet was here.", "He left early!", "Why?"])
    }

    @Test func keepsHeadersApartAndDropsPageNumbers() {
        let page = ScannedPage(lines: [
            line("124", top: 0.95), line("WALDEN", top: 0.95),
            line("Our life is frittered", top: 0.85), line("away by detail. Simplify.", top: 0.82)
        ])
        #expect(page.sentences.map(\.text) == ["WALDEN", "Our life is frittered away by detail.", "Simplify."])
        #expect(page.sentences.map(\.paragraph) == [0, 1, 1])
    }

    @Test func savesPickedSentencesInReadingOrder() {
        let page = ScannedPage(lines: [
            line("One is here. Two is here. Three is here.", top: 0.9), line("Four is here.", top: 0.7)
        ])
        #expect(page.text(picking: [2, 0]) == "One is here. Three is here.")
        #expect(page.text(picking: [3, 1]) == "Two is here.\n\nFour is here.")
        #expect(page.text(picking: []) == "One is here. Two is here. Three is here.\n\nFour is here.")
    }

    @Test func emptyPageHasNoText() {
        #expect(ScannedPage(lines: []).isEmpty)
        #expect(ScannedPage(lines: [line("  ", top: 0.9), line("12", top: 0.1)]).isEmpty)
    }

    @Test func scansOnlyWhatThePreviewShows() {
        #expect(visibleRect(of: CGSize(width: 2160, height: 3840), in: CGSize(width: 400, height: 600))
            == CGRect(x: 0, y: 300, width: 2160, height: 3240))
        #expect(visibleRect(of: CGSize(width: 400, height: 200), in: CGSize(width: 100, height: 100))
            == CGRect(x: 100, y: 0, width: 200, height: 200))
    }

    // MARK: Books and library

    @Test func bookStaysSetUntilChanged() throws {
        let name = "BookShelfTests"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }

        let shelf = BookShelf(defaults: defaults)
        shelf.choose("Walden")
        shelf.choose(" Emma ")
        #expect(BookShelf(defaults: defaults).current == "Emma")

        shelf.choose("")
        #expect(BookShelf(defaults: defaults).current == "")
        #expect(BookShelf(defaults: defaults).books == ["Emma", "Walden"])
    }

    @Test func libraryGroupsByBookAndSearches() {
        let snippets = [
            Snippet(text: "First", source: "Walden", timestamp: Date(timeIntervalSince1970: 1)),
            Snippet(text: "Second", source: "Emma", tags: ["quote"], timestamp: Date(timeIntervalSince1970: 2)),
            Snippet(text: "Third", source: "", timestamp: Date(timeIntervalSince1970: 3)),
            Snippet(text: "Fourth", source: "Walden", tags: ["book-snippet"], timestamp: Date(timeIntervalSince1970: 4))
        ]
        let sections = LibrarySection.make(from: snippets)
        #expect(sections.map(\.book) == ["Walden", "No book", "Emma"])
        #expect(sections[0].snippets.map(\.text) == ["Fourth", "First"])

        #expect(LibrarySection.make(from: snippets, matching: "QUOTE").map(\.book) == ["Emma"])
        #expect(LibrarySection.make(from: snippets, matching: "walden").first?.snippets.count == 2)
        #expect(LibrarySection.make(from: snippets, matching: "book-snippet").isEmpty)
    }

    @Test func readsPassagesSavedByEarlierVersions() throws {
        let json = """
        [{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","text":"Old","timestamp":1,"source":"Walden","tags":["book-snippet","insight"]}]
        """
        let snippet = try #require(JSONDecoder().decode([Snippet].self, from: Data(json.utf8)).first)
        #expect(snippet.book == "Walden")
        #expect(snippet.visibleTags == ["insight"])
    }

    // MARK: Colors

    /// WCAG AA asks for a contrast of at least 4.5:1 for body text.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func textIsReadableOnEverySurface(style: UIUserInterfaceStyle) {
        for surface in [Theme.screenUIColor, Theme.cardUIColor] {
            for text in [UIColor.label, Theme.mutedTextUIColor] {
                #expect(contrast(text, surface, style) >= 4.5)
            }
        }
        #expect(contrast(.label, Theme.highlightUIColor, style) >= 4.5)
        #expect(contrast(Theme.buttonTextUIColor, Theme.buttonUIColor, style) >= 4.5)
    }

    private func line(_ text: String, top: CGFloat) -> RecognizedLine {
        RecognizedLine(text: text, box: CGRect(x: 0.1, y: top - 0.02, width: 0.8, height: 0.02))
    }

    private func contrast(_ first: UIColor, _ second: UIColor, _ style: UIUserInterfaceStyle) -> CGFloat {
        let traits = UITraitCollection(userInterfaceStyle: style)
        let values = [first, second].map { luminance($0.resolvedColor(with: traits)) }.sorted()
        return (values[1] + 0.05) / (values[0] + 0.05)
    }

    private func luminance(_ color: UIColor) -> CGFloat {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        let linear = [red, green, blue].map { $0 <= 0.03928 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
    }
}
