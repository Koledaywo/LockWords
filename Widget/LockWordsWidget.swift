import SwiftUI
import WidgetKit

struct PhraseEntry: TimelineEntry {
    let date: Date
    let phrase: Phrase
}

struct PhraseProvider: TimelineProvider {
    func placeholder(in context: Context) -> PhraseEntry {
        PhraseEntry(date: .now, phrase: PhraseBook.fallback)
    }

    func getSnapshot(in context: Context, completion: @escaping (PhraseEntry) -> Void) {
        completion(PhraseEntry(date: .now, phrase: PhraseBook.phrase(for: .now)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PhraseEntry>) -> Void) {
        let start = PhraseBook.startOfHour(.now)
        let entries = (0..<48).map { i -> PhraseEntry in
            let date = start.addingTimeInterval(Double(i) * 3600)
            return PhraseEntry(date: date, phrase: PhraseBook.phrase(for: date))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct PhraseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PhraseEntry

    var body: some View {
        switch family {
        case .accessoryInline:
            Text("\(entry.phrase.en) — \(entry.phrase.ru)")
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.phrase.en)
                    .font(.headline)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)
                Text(entry.phrase.ru)
                    .font(.caption)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            VStack(alignment: .leading, spacing: 6) {
                Text("\(entry.phrase.level) · \(entry.phrase.kind)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(entry.phrase.en)
                    .font(.title3.weight(.bold))
                    .minimumScaleFactor(0.6)
                Text(entry.phrase.ru)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .minimumScaleFactor(0.7)
                if family != .systemSmall, let example = entry.phrase.example {
                    Text(example)
                        .font(.footnote.italic())
                        .minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

struct LockWordsWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LockWordsWidget", provider: PhraseProvider()) { entry in
            PhraseWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("English phrase")
        .description("Новое английское слово или фраза каждый час.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline, .systemSmall, .systemMedium])
    }
}

@main
struct LockWordsWidgetBundle: WidgetBundle {
    var body: some Widget {
        LockWordsWidget()
    }
}
