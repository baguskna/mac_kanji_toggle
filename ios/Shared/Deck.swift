import Foundation

// MARK: - Deck models

struct Compound: Codable, Identifiable {
    let word: String
    let kana: String
    let meaning: String

    var id: String { "\(word)-\(kana)" }
}

struct KanjiEntry: Codable, Identifiable {
    let char: String
    let level: Int
    let strokes: Int
    let on: [String]
    let kun: [String]
    let meaning: String
    let compounds: [Compound]

    var id: String { "\(level)-\(char)" }
}

struct VocabularyExample: Codable {
    let jp: String
    let kana: String
    let en: String
}

struct KotobaEntry: Codable, Identifiable {
    let word: String
    let kana: String
    let level: Int
    let pos: String
    let meaning: String
    let example: VocabularyExample

    var id: String { "\(level)-\(word)" }
}

// MARK: - Modes and cards

enum StudyMode: String, Codable, CaseIterable, Identifiable {
    case kanji
    case kotoba

    var id: String { rawValue }

    var jpLabel: String {
        switch self {
        case .kanji: return "漢字"
        case .kotoba: return "言葉"
        }
    }

    var enLabel: String {
        switch self {
        case .kanji: return "KANJI"
        case .kotoba: return "KOTOBA"
        }
    }
}

struct StudyCard {
    let level: Int
    let mode: StudyMode
    let headword: String
    let reading: String
    let meaning: String
    let example: VocabularyExample?
    let compounds: [Compound]
    let onReadings: [String]
    let kunReadings: [String]

    var badge: String { "N\(level)" }
    var id: String { "\(level):\(mode.rawValue):\(headword)" }

    /// Compact `音 イチ  訓 ひと` line for the Lock Screen widget.
    var readingsSummary: String {
        var parts: [String] = []
        if !onReadings.isEmpty {
            parts.append("音 " + onReadings.prefix(3).joined(separator: "・"))
        }
        if !kunReadings.isEmpty {
            parts.append("訓 " + kunReadings.prefix(3).joined(separator: "・"))
        }
        return parts.joined(separator: "  ")
    }

    /// Single-line summary for the `accessoryInline` Lock Screen family, which
    /// spans the full widget row but only renders one line of text.
    var inlineSummary: String {
        var parts = ["\(headword) \(badge)"]
        if mode == .kanji {
            if !onReadings.isEmpty {
                parts.append("音 " + onReadings.prefix(2).joined(separator: "・"))
            }
            if !kunReadings.isEmpty {
                parts.append("訓 " + kunReadings.prefix(2).joined(separator: "・"))
            }
            if parts.count == 1 {
                parts.append(meaning)
            }
        } else {
            parts.append(reading)
            parts.append(meaning)
        }
        return parts.joined(separator: "  ")
    }
}

// MARK: - Deck loading

final class DeckStore {
    static let shared = DeckStore()
    static let levels = [5, 4, 3]

    private var kanji: [Int: [KanjiEntry]] = [:]
    private var kotoba: [Int: [KotobaEntry]] = [:]

    init(bundle: Bundle = .main) {
        kanji[5] = Self.load("kanji_n5", from: bundle)
        kanji[4] = Self.load("kanji_n4", from: bundle)
        kanji[3] = Self.load("kanji", from: bundle)

        kotoba[5] = Self.load("kotoba_n5", from: bundle)
        kotoba[4] = Self.load("kotoba_n4", from: bundle)
        kotoba[3] = Self.load("kotoba", from: bundle)
    }

    private static func load<T: Decodable>(_ name: String, from bundle: Bundle) -> [T] {
        guard let url = bundle.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let entries = try? JSONDecoder().decode([T].self, from: data) else {
            return []
        }
        return entries
    }

    func count(level: Int, mode: StudyMode) -> Int {
        switch mode {
        case .kanji: return kanji[level]?.count ?? 0
        case .kotoba: return kotoba[level]?.count ?? 0
        }
    }

    func card(level: Int, mode: StudyMode, index: Int) -> StudyCard? {
        switch mode {
        case .kanji:
            guard let entries = kanji[level], !entries.isEmpty else { return nil }
            let entry = entries[((index % entries.count) + entries.count) % entries.count]
            let reading = entry.on.first ?? entry.kun.first ?? ""
            return StudyCard(level: level,
                             mode: .kanji,
                             headword: entry.char,
                             reading: reading,
                             meaning: entry.meaning,
                             example: nil,
                             compounds: entry.compounds,
                             onReadings: entry.on,
                             kunReadings: entry.kun)

        case .kotoba:
            guard let entries = kotoba[level], !entries.isEmpty else { return nil }
            let entry = entries[((index % entries.count) + entries.count) % entries.count]
            return StudyCard(level: level,
                             mode: .kotoba,
                             headword: entry.word,
                             reading: entry.kana,
                             meaning: entry.meaning,
                             example: entry.example,
                             compounds: [],
                             onReadings: [],
                             kunReadings: [])
        }
    }
}
