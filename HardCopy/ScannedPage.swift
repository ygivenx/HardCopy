import NaturalLanguage
import UIKit

/// A line of printed text and where it sits on the page, in Vision's
/// normalized coordinates (origin at the bottom left).
struct RecognizedLine {
    let text: String
    let box: CGRect
}

struct Sentence: Identifiable, Equatable {
    let id: Int
    let paragraph: Int
    let text: String
}

/// The text of one scan, with the printed line breaks removed and split into sentences.
struct ScannedPage {
    let sentences: [Sentence]

    var isEmpty: Bool { sentences.isEmpty }

    init(lines: [RecognizedLine]) {
        var sentences: [Sentence] = []
        for (index, paragraph) in Self.paragraphs(in: lines).enumerated() {
            for text in Self.split(Self.join(paragraph)) {
                sentences.append(Sentence(id: sentences.count, paragraph: index, text: text))
            }
        }
        self.sentences = sentences
    }

    /// The picked sentences in reading order, or the whole page if none are picked.
    func text(picking picked: Set<Int>) -> String {
        let chosen = picked.isEmpty ? sentences : sentences.filter { picked.contains($0.id) }
        var result = ""
        for (index, sentence) in chosen.enumerated() {
            if index > 0 {
                result += sentence.paragraph == chosen[index - 1].paragraph ? " " : "\n\n"
            }
            result += sentence.text
        }
        return result
    }

    /// Groups lines into blocks separated by a large gap, such as the one under a
    /// running header. Page numbers standing on their own are left out.
    static func paragraphs(in lines: [RecognizedLine]) -> [[String]] {
        let lines = lines.compactMap { line -> RecognizedLine? in
            let text = line.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty, !text.allSatisfy(\.isNumber) else { return nil }
            return RecognizedLine(text: text, box: line.box)
        }
        guard !lines.isEmpty else { return [] }

        let height = lines.map(\.box.height).sorted()[lines.count / 2]
        var result: [[String]] = []
        for (index, line) in lines.enumerated() {
            if index > 0, lines[index - 1].box.minY - line.box.maxY <= height {
                result[result.count - 1].append(line.text)
            } else {
                result.append([line.text])
            }
        }
        return result
    }

    /// Joins printed lines, putting words split by a hyphen back together.
    static func join(_ lines: [String]) -> String {
        lines.reduce("") { text, line in
            if text.isEmpty { return line }
            guard text.hasSuffix("-"), let next = line.first, next.isLowercase else {
                return text + " " + line
            }
            let start = String(text.dropLast().reversed().prefix(while: \.isLetter).reversed())
            guard !start.isEmpty else { return text + " " + line }

            // "well-" + "known" keeps its hyphen, "manage-" + "ment" doesn't
            let end = String(line.prefix(while: \.isLetter))
            let isCompound = !isWord(start + end) && isWord(start) && isWord(end)
            return (isCompound ? text : String(text.dropLast())) + line
        }
    }

    static func split(_ text: String) -> [String] {
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = text
        let pieces = tokenizer.tokens(for: text.startIndex..<text.endIndex)
            .map { text[$0].trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        // The tokenizer can stop after a title, as in "Mr. Bennet"
        let titles: Set<String> = ["Mr.", "Mrs.", "Ms.", "Dr.", "St."]
        return pieces.reduce(into: []) { result, piece in
            if let last = result.last?.split(separator: " ").last, titles.contains(String(last)) {
                result[result.count - 1] += " " + piece
            } else {
                result.append(piece)
            }
        }
    }

    private static func isWord(_ word: String) -> Bool {
        let range = NSRange(location: 0, length: word.utf16.count)
        let misspelled = UITextChecker().rangeOfMisspelledWord(
            in: word, range: range, startingAt: 0, wrap: false, language: "en_US"
        )
        return misspelled.location == NSNotFound
    }
}
