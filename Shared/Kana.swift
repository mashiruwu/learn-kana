import Foundation

/// The two Japanese syllabaries the app teaches.
enum KanaScript: String, Codable, CaseIterable, Identifiable, Sendable {
    case hiragana, katakana
    var id: String { rawValue }

    var title: String {
        switch self {
        case .hiragana: String(localized: "Hiragana")
        case .katakana: String(localized: "Katakana")
        }
    }

    /// A representative glyph for icons and tiles.
    var sample: String { self == .hiragana ? "あ" : "ア" }
}

/// A widget opens a practice session for the specific kana shown on its face.
enum KanaLink {
    static func url(for kana: String) -> URL? {
        var components = URLComponents()
        components.scheme = "lingraph"
        components.host = "write"
        components.queryItems = [URLQueryItem(name: "kana", value: kana)]
        return components.url
    }

    static func character(from url: URL) -> KanaCharacter? {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme == "lingraph", components.host == "write",
              let kana = components.queryItems?.first(where: { $0.name == "kana" })?.value else { return nil }
        return KanaCatalog.character(kana)
    }
}

/// Basic sounds, voiced sounds (dakuten/handakuten) and combinations (yōon).
enum KanaKind: String, Codable, CaseIterable, Identifiable, Sendable {
    case basic, dakuten, combo
    var id: String { rawValue }

    var title: String {
        switch self {
        case .basic: String(localized: "Basic")
        case .dakuten: String(localized: "Voiced")
        case .combo: String(localized: "Combinations")
        }
    }
}

struct KanaCharacter: Identifiable, Hashable, Codable, Sendable {
    /// The glyph is its own stable identity (used for storage keys too).
    var id: String { kana }
    let kana: String
    let romaji: String
    let script: KanaScript
    let kind: KanaKind
    /// Consonant row key ("", "k", "s", …) used to group lessons.
    let row: String
    /// Stroke count in standard textbook form; nil for combinations.
    let strokes: Int?
}

/// A short group of kana learned together, one stop on the learning path.
struct KanaUnit: Identifiable, Hashable, Sendable {
    let id: String
    let script: KanaScript
    let kind: KanaKind
    let kana: [KanaCharacter]

    /// e.g. "あ row" — the first glyph names the unit.
    var title: String {
        String(localized: "\(kana.first?.kana ?? "") row", comment: "Learning path unit name, e.g. 'あ row'")
    }

    var preview: String { kana.prefix(5).map(\.kana).joined(separator: " ") }
}

enum KanaCatalog {
    // MARK: Source tables (hiragana; katakana is derived by Unicode offset)

    private static let basicTable: [(String, String, String, Int, Int)] = [
        // kana, romaji, row, hiragana strokes, katakana strokes
        ("あ", "a", "", 3, 2), ("い", "i", "", 2, 2), ("う", "u", "", 2, 3), ("え", "e", "", 2, 3), ("お", "o", "", 3, 3),
        ("か", "ka", "k", 3, 2), ("き", "ki", "k", 4, 3), ("く", "ku", "k", 1, 2), ("け", "ke", "k", 3, 3), ("こ", "ko", "k", 2, 2),
        ("さ", "sa", "s", 3, 3), ("し", "shi", "s", 1, 3), ("す", "su", "s", 2, 2), ("せ", "se", "s", 3, 2), ("そ", "so", "s", 1, 2),
        ("た", "ta", "t", 4, 3), ("ち", "chi", "t", 2, 3), ("つ", "tsu", "t", 1, 3), ("て", "te", "t", 1, 3), ("と", "to", "t", 2, 2),
        ("な", "na", "n", 4, 2), ("に", "ni", "n", 3, 2), ("ぬ", "nu", "n", 2, 2), ("ね", "ne", "n", 2, 4), ("の", "no", "n", 1, 1),
        ("は", "ha", "h", 3, 2), ("ひ", "hi", "h", 1, 2), ("ふ", "fu", "h", 4, 1), ("へ", "he", "h", 1, 1), ("ほ", "ho", "h", 4, 4),
        ("ま", "ma", "m", 3, 2), ("み", "mi", "m", 2, 3), ("む", "mu", "m", 3, 2), ("め", "me", "m", 2, 2), ("も", "mo", "m", 3, 3),
        ("や", "ya", "y", 3, 2), ("ゆ", "yu", "y", 2, 2), ("よ", "yo", "y", 2, 3),
        ("ら", "ra", "r", 2, 2), ("り", "ri", "r", 2, 2), ("る", "ru", "r", 1, 2), ("れ", "re", "r", 2, 1), ("ろ", "ro", "r", 1, 3),
        ("わ", "wa", "w", 2, 2), ("を", "wo", "w", 3, 3), ("ん", "n", "w", 1, 2),
    ]

    private static let dakutenTable: [(String, String, String, Int)] = [
        ("が", "ga", "g", 5), ("ぎ", "gi", "g", 6), ("ぐ", "gu", "g", 3), ("げ", "ge", "g", 5), ("ご", "go", "g", 4),
        ("ざ", "za", "z", 5), ("じ", "ji", "z", 3), ("ず", "zu", "z", 4), ("ぜ", "ze", "z", 5), ("ぞ", "zo", "z", 3),
        ("だ", "da", "d", 6), ("ぢ", "ji", "d", 4), ("づ", "zu", "d", 3), ("で", "de", "d", 3), ("ど", "do", "d", 4),
        ("ば", "ba", "b", 5), ("び", "bi", "b", 3), ("ぶ", "bu", "b", 6), ("べ", "be", "b", 3), ("ぼ", "bo", "b", 6),
        ("ぱ", "pa", "p", 4), ("ぴ", "pi", "p", 2), ("ぷ", "pu", "p", 5), ("ぺ", "pe", "p", 2), ("ぽ", "po", "p", 5),
    ]

    private static let comboTable: [(String, String, String)] = [
        ("きゃ", "kya", "k"), ("きゅ", "kyu", "k"), ("きょ", "kyo", "k"),
        ("しゃ", "sha", "s"), ("しゅ", "shu", "s"), ("しょ", "sho", "s"),
        ("ちゃ", "cha", "t"), ("ちゅ", "chu", "t"), ("ちょ", "cho", "t"),
        ("にゃ", "nya", "n"), ("にゅ", "nyu", "n"), ("にょ", "nyo", "n"),
        ("ひゃ", "hya", "h"), ("ひゅ", "hyu", "h"), ("ひょ", "hyo", "h"),
        ("みゃ", "mya", "m"), ("みゅ", "myu", "m"), ("みょ", "myo", "m"),
        ("りゃ", "rya", "r"), ("りゅ", "ryu", "r"), ("りょ", "ryo", "r"),
        ("ぎゃ", "gya", "g"), ("ぎゅ", "gyu", "g"), ("ぎょ", "gyo", "g"),
        ("じゃ", "ja", "z"), ("じゅ", "ju", "z"), ("じょ", "jo", "z"),
        ("びゃ", "bya", "b"), ("びゅ", "byu", "b"), ("びょ", "byo", "b"),
        ("ぴゃ", "pya", "p"), ("ぴゅ", "pyu", "p"), ("ぴょ", "pyo", "p"),
    ]

    // MARK: Public catalog

    static let all: [KanaCharacter] = KanaScript.allCases.flatMap { characters(for: $0) }
    static let byID: [String: KanaCharacter] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    static func character(_ kana: String) -> KanaCharacter? { byID[kana] }

    static func characters(for script: KanaScript, kind: KanaKind? = nil) -> [KanaCharacter] {
        let list: [KanaCharacter]
        switch script {
        case .hiragana: list = hiragana
        case .katakana: list = katakana
        }
        guard let kind else { return list }
        return list.filter { $0.kind == kind }
    }

    static let basic: [KanaCharacter] = all.filter { $0.kind == .basic }

    private static let hiragana: [KanaCharacter] = build(.hiragana)
    private static let katakana: [KanaCharacter] = build(.katakana)

    private static func build(_ script: KanaScript) -> [KanaCharacter] {
        func convert(_ text: String) -> String { script == .hiragana ? text : toKatakana(text) }
        var result: [KanaCharacter] = basicTable.map { entry in
            KanaCharacter(kana: convert(entry.0), romaji: entry.1, script: script, kind: .basic, row: entry.2,
                          strokes: script == .hiragana ? entry.3 : entry.4)
        }
        result += dakutenTable.map { entry -> KanaCharacter in
            let base = basicTable.first { b in b.2 == baseRow(of: entry.2) && b.1.last == entry.1.last }
            let baseStrokes = (script == .hiragana ? base?.3 : base?.4) ?? 0
            let marks = entry.2 == "p" ? 1 : 2
            let strokes = script == .hiragana ? entry.3 : baseStrokes + marks
            return KanaCharacter(kana: convert(entry.0), romaji: entry.1, script: script, kind: .dakuten, row: entry.2, strokes: strokes)
        }
        result += comboTable.map { entry in
            KanaCharacter(kana: convert(entry.0), romaji: entry.1, script: script, kind: .combo, row: entry.2, strokes: nil)
        }
        return result
    }

    private static func baseRow(of voicedRow: String) -> String {
        switch voicedRow {
        case "g": "k"
        case "z": "s"
        case "d": "t"
        case "b", "p": "h"
        default: voicedRow
        }
    }

    /// Hiragana → katakana by the fixed Unicode offset between the two blocks.
    static func toKatakana(_ text: String) -> String {
        String(String.UnicodeScalarView(text.unicodeScalars.map { scalar in
            (0x3041...0x3096).contains(scalar.value) ? UnicodeScalar(scalar.value + 0x60) ?? scalar : scalar
        }))
    }

    /// Hiragana ⇄ katakana counterpart of the same sound.
    static func counterpart(of kana: KanaCharacter) -> KanaCharacter? {
        all.first { $0.script != kana.script && $0.kind == kana.kind && $0.romaji == kana.romaji && $0.row == kana.row }
    }

    // MARK: Learning path

    /// Units in teaching order: basic rows, then voiced rows, then combinations.
    static func units(for script: KanaScript) -> [KanaUnit] {
        let list = characters(for: script)
        var units: [KanaUnit] = []
        for kind in KanaKind.allCases {
            var seen: [String] = []
            for kana in list where kana.kind == kind && !seen.contains(kana.row) { seen.append(kana.row) }
            var rows = seen.map { row in list.filter { $0.kind == kind && $0.row == row } }
            if kind == .combo {
                // Combinations are learned three rows at a time; they are easy once basics are known.
                rows = stride(from: 0, to: rows.count, by: 3).map { rows[$0..<min($0 + 3, rows.count)].flatMap { $0 } }
            }
            for (index, kana) in rows.enumerated() {
                units.append(KanaUnit(id: "\(script.rawValue)-\(kind.rawValue)-\(index)", script: script, kind: kind, kana: kana))
            }
        }
        return units
    }

    // MARK: Kana of the day

    /// The same basic kana for everyone on a given calendar day, cycling through all 92.
    static func kanaOfTheDay(for date: Date, calendar: Calendar = .current) -> KanaCharacter {
        let start = calendar.startOfDay(for: date)
        let day = Int((start.timeIntervalSince1970 + Double(calendar.timeZone.secondsFromGMT(for: start))) / 86_400)
        let index = ((day * 37) % basic.count + basic.count) % basic.count // 37 is coprime with 92: visits every kana.
        return basic[index]
    }
}
