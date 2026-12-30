import SwiftUI

/// Shows a scanned page. Tapping a sentence highlights it.
struct PickView: View {
    let page: ScannedPage
    let book: String
    @Binding var picked: Set<Int>
    let onRetake: () -> Void
    let onSave: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Retake", action: onRetake)
                    .font(.headline)
                    .frame(minHeight: 44)
                Spacer()
                Text(book.isEmpty ? "No book" : book)
                    .font(.subheadline)
                    .foregroundStyle(Theme.mutedText)
                    .lineLimit(1)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 24)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Tap the sentences you want")
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)

                    pageText
                }
                .frame(maxWidth: 640, alignment: .leading)
                .padding(24)
                .frame(maxWidth: .infinity)
            }

            Divider()
            Button(saveLabel, action: onSave)
                .buttonStyle(MainButtonStyle())
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
        }
        .foregroundStyle(.primary)
        .background(Theme.screen)
    }

    /// Each sentence is a link, because that is how part of a Text can take taps.
    private var pageText: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(paragraphs, id: \.first?.id) { sentences in
                Text(attributed(sentences))
            }
        }
        .font(.system(.title3, design: .serif))
        .lineSpacing(7)
        .tint(.primary)
        .environment(\.openURL, OpenURLAction { url in
            if let id = Int(url.lastPathComponent) { toggle(id) }
            return .handled
        })
        .accessibilityRepresentation {
            VStack(alignment: .leading) {
                ForEach(page.sentences) { sentence in
                    Toggle(sentence.text, isOn: Binding(
                        get: { picked.contains(sentence.id) },
                        set: { _ in toggle(sentence.id) }
                    ))
                }
            }
        }
    }

    private var paragraphs: [[Sentence]] {
        Dictionary(grouping: page.sentences, by: \.paragraph)
            .sorted { $0.key < $1.key }
            .map(\.value)
    }

    private func attributed(_ sentences: [Sentence]) -> AttributedString {
        var result = AttributedString()
        for sentence in sentences {
            var part = AttributedString(sentence.text)
            part.link = URL(string: "clikcopy://sentence/\(sentence.id)")
            if picked.contains(sentence.id) {
                part.backgroundColor = Theme.highlight
            }
            if !result.characters.isEmpty { result += AttributedString(" ") }
            result += part
        }
        return result
    }

    private var saveLabel: String {
        switch picked.count {
        case 0: return "Save and copy the whole page"
        case 1: return "Save and copy 1 sentence"
        default: return "Save and copy \(picked.count) sentences"
        }
    }

    private func toggle(_ id: Int) {
        picked.formSymmetricDifference([id])
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
