import Foundation

/// Mnemonics and example words, bundled as `kana-content.json` with every language inside.
struct KanaContent: Sendable {
    struct Entry: Decodable, Sendable {
        let word: String
        let wordRomaji: String
        let meaning: [String: String]
        let mnemonic: [String: String]
    }

    static let shared = KanaContent(bundle: .main)

    private let entries: [String: Entry]

    init(bundle: Bundle) {
        guard let url = bundle.url(forResource: "kana-content", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: Entry].self, from: data) else {
            entries = [:]
            return
        }
        entries = decoded
    }

    /// The content language: the app's own localization, so it always matches the UI.
    static var language: String {
        let code = Bundle.main.preferredLocalizations.first ?? "en"
        if code.hasPrefix("pt") { return "pt-BR" }
        if code.hasPrefix("es") { return "es" }
        return "en"
    }

    func entry(for kana: String) -> Entry? { entries[kana] }

    func mnemonic(for kana: KanaCharacter, language: String = KanaContent.language) -> String? {
        if let text = entries[kana.kana]?.mnemonic[language] ?? entries[kana.kana]?.mnemonic["en"] { return text }
        return KanaContent.ruleHint(for: kana)
    }

    func example(for kana: KanaCharacter, language: String = KanaContent.language) -> (word: String, romaji: String, meaning: String)? {
        guard let entry = entries[kana.kana] else { return nil }
        return (entry.word, entry.wordRomaji, entry.meaning[language] ?? entry.meaning["en"] ?? "")
    }

    /// Voiced kana and combinations follow rules, so they get a rule instead of a picture story.
    static func ruleHint(for kana: KanaCharacter) -> String? {
        switch kana.kind {
        case .basic:
            return nil
        case .dakuten:
            guard let base = baseKana(of: kana) else { return nil }
            if kana.row == "p" {
                return String(localized: "A small circle turns \(base.kana) (\(base.romaji)) into \(kana.kana) (\(kana.romaji)).")
            }
            return String(localized: "Two small ticks voice \(base.kana) (\(base.romaji)) into \(kana.kana) (\(kana.romaji)).")
        case .combo:
            let first = String(kana.kana.prefix(1))
            let small = String(kana.kana.suffix(1))
            return String(localized: "\(first) plus a small \(small) blend into one sound: \(kana.romaji).")
        }
    }

    /// The unvoiced kana a dakuten/handakuten kana is built on (が → か).
    static func baseKana(of kana: KanaCharacter) -> KanaCharacter? {
        guard kana.kind == .dakuten, let scalar = kana.kana.unicodeScalars.first else { return nil }
        let step: UInt32 = kana.row == "p" ? 2 : 1
        guard let base = UnicodeScalar(scalar.value - step) else { return nil }
        return KanaCatalog.character(String(Character(base)))
    }
}
