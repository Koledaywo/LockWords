import SwiftUI
import WidgetKit

@main
struct LockWordsApp: App {
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { WidgetCenter.shared.reloadAllTimelines() }
        }
    }
}

struct ContentView: View {
    @State private var now = Date.now
    private let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    private var upcoming: [(Date, Phrase)] {
        let start = PhraseBook.startOfHour(now)
        return (1...12).map { i in
            let d = start.addingTimeInterval(Double(i) * 3600)
            return (d, PhraseBook.phrase(for: d))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Сейчас") {
                    PhraseRow(phrase: PhraseBook.phrase(for: now), large: true)
                }
                Section("Дальше") {
                    ForEach(upcoming, id: \.0) { date, phrase in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(date, format: .dateTime.hour().minute())
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            PhraseRow(phrase: phrase, large: false)
                        }
                    }
                }
                Section("Как поставить на экран блокировки") {
                    Text("Зажми экран блокировки → «Настроить» → «Экран блокировки» → нажми на область виджетов под часами → выбери LockWords.")
                        .font(.footnote)
                }
                Section {
                    Text("Всего фраз: \(PhraseBook.all.count). Полный круг ≈ \(PhraseBook.all.count / 24) дн.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                ThanksSection()
            }
            .navigationTitle("LockWords")
        }
        .onReceive(timer) { now = $0 }
    }
}

struct ThanksSection: View {
    private static let address = "TRsEnPNvMP9dvuNVsS7U9Z3ZhrwnT3WLEy"
    private static let repo = URL(string: "https://github.com/Koledaywo/LockWords")!
    @State private var copied = false

    var body: some View {
        Section {
            Text("Если LockWords помогает учить английский, можно сказать спасибо в USDT (TRC20).")
                .font(.footnote)
            Text(Self.address)
                .font(.system(.footnote, design: .monospaced))
                .textSelection(.enabled)
            Button(copied ? "Скопировано ✓" : "Скопировать адрес") {
                UIPasteboard.general.string = Self.address
                copied = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { copied = false }
            }
            Link("Исходники на GitHub", destination: Self.repo)
        } header: {
            Text("Say thanks")
        }
    }
}

struct PhraseRow: View {
    let phrase: Phrase
    let large: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(phrase.level) · \(phrase.kind)")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(phrase.en)
                .font(large ? .title2.bold() : .headline)
            if !phrase.ipa.isEmpty {
                Text(phrase.ipa)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Text(phrase.ru)
                .foregroundStyle(.secondary)
            ForEach(phrase.examples, id: \.self) { example in
                Text("• " + example)
                    .font(.footnote.italic())
            }
        }
        .padding(.vertical, large ? 6 : 2)
    }
}
