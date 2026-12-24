import Foundation

struct Phrase: Hashable {
    let level: String
    let kind: String
    let en: String
    let ru: String
    let examples: [String]
    let ipa: String
}

enum PhraseBook {
    static func phrase(for date: Date) -> Phrase {
        let n = all.count
        guard n > 0 else { return fallback }
        let hour = Int(floor(date.timeIntervalSince1970 / 3600))
        return all[((hour % n) * step + 7) % n]
    }

    static func startOfHour(_ date: Date) -> Date {
        Date(timeIntervalSince1970: floor(date.timeIntervalSince1970 / 3600) * 3600)
    }

    static let fallback = Phrase(level: "B1", kind: "sentence", en: "Keep going.", ru: "Продолжай.", examples: ["Keep going, you're almost there."], ipa: "/kiːp ˈgoʊɪŋ/")

    // phrases.txt: level|kind|en|ru|example1|example2|ipa — одна фраза на строку, уже перемешано.
    static let all: [Phrase] = {
        guard let url = Bundle.main.url(forResource: "phrases", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return text.split(separator: "\n").compactMap { line in
            let f = line.split(separator: "|", omittingEmptySubsequences: false).map {
                $0.trimmingCharacters(in: .whitespaces)
            }
            guard f.count >= 4, !f[2].isEmpty, !f[3].isEmpty else { return nil }
            let field = { (i: Int) in i < f.count ? f[i] : "" }
            let examples = [field(4), field(5)].filter { !$0.isEmpty }
            return Phrase(level: f[0], kind: kindName(f[1]), en: f[2], ru: f[3], examples: examples, ipa: field(6))
        }
    }()

    private static func kindName(_ code: String) -> String {
        switch code {
        case "w": return "word"
        case "pv": return "phrasal verb"
        case "id": return "idiom"
        case "col": return "collocation"
        case "s": return "phrase"
        default: return code
        }
    }

    // Шаг, взаимно простой с размером списка: часы обходят все фразы без повторов.
    private static let step: Int = {
        let n = max(all.count, 1)
        var a = max(1, Int(Double(n) * 0.618))
        while gcd(a, n) != 1 { a += 1 }
        return a
    }()

    private static func gcd(_ a: Int, _ b: Int) -> Int {
        b == 0 ? a : gcd(b, a % b)
    }
}
