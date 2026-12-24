import AppIntents
import SwiftUI
import WidgetKit

// Сколько часов «пролистано» кнопками ◀ ▶. Почасовая смена идёт дальше от выбранной фразы.
enum PhraseShift {
    private static let key = "phraseShift"
    static var hours: Int {
        get { UserDefaults.standard.integer(forKey: key) }
        set { UserDefaults.standard.set(newValue, forKey: key) }
    }
    static func phrase(for date: Date) -> Phrase {
        PhraseBook.phrase(for: date.addingTimeInterval(Double(hours) * 3600))
    }
}

struct ShiftPhraseIntent: AppIntent {
    static var title: LocalizedStringResource = "Next or previous phrase"
    static var isDiscoverable = false

    @Parameter(title: "Step") var step: Int

    init() {}
    init(step: Int) { self.step = step }

    func perform() async throws -> some IntentResult {
        PhraseShift.hours += step
        return .result()
    }
}

struct ShiftButtons: View {
    var body: some View {
        HStack(spacing: 2) {
            button("chevron.left", step: -1)
            button("chevron.right", step: 1)
        }
    }

    private func button(_ icon: String, step: Int) -> some View {
        Button(intent: ShiftPhraseIntent(step: step)) {
            Image(systemName: icon)
                .font(.caption.weight(.bold))
                .frame(width: 22, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct PhraseEntry: TimelineEntry {
    let date: Date
    let phrase: Phrase
}

struct PhraseProvider: TimelineProvider {
    func placeholder(in context: Context) -> PhraseEntry {
        PhraseEntry(date: .now, phrase: PhraseBook.fallback)
    }

    func getSnapshot(in context: Context, completion: @escaping (PhraseEntry) -> Void) {
        completion(PhraseEntry(date: .now, phrase: PhraseShift.phrase(for: .now)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PhraseEntry>) -> Void) {
        let start = PhraseBook.startOfHour(.now)
        let entries = (0..<48).map { i -> PhraseEntry in
            let date = start.addingTimeInterval(Double(i) * 3600)
            return PhraseEntry(date: date, phrase: PhraseShift.phrase(for: date))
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
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 2) {
                    Text(entry.phrase.en)
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Spacer(minLength: 0)
                    ShiftButtons()
                }
                if !entry.phrase.ipa.isEmpty {
                    Text(entry.phrase.ipa)
                        .font(.caption2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(.secondary)
                }
                Text(entry.phrase.ru)
                    .font(.caption2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .foregroundStyle(.secondary)
                if let example = entry.phrase.examples.first {
                    Text(example)
                        .font(.caption.italic())
                        .lineLimit(entry.phrase.ipa.isEmpty ? 2 : 1)
                        .minimumScaleFactor(0.7)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("\(entry.phrase.level) · \(entry.phrase.kind)")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                    ShiftButtons()
                }
                Text(entry.phrase.en)
                    .font(.title3.weight(.bold))
                    .minimumScaleFactor(0.6)
                if !entry.phrase.ipa.isEmpty {
                    Text(entry.phrase.ipa)
                        .font(.caption)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(.secondary)
                }
                Text(entry.phrase.ru)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .minimumScaleFactor(0.7)
                ForEach(entry.phrase.examples.prefix(family == .systemSmall ? 1 : 2), id: \.self) { example in
                    Text(example)
                        .font(.footnote.italic())
                        .minimumScaleFactor(0.6)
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
