import Foundation

/// Builds answer choices. Look-alike kana come first: telling them apart is the hard part of learning kana.
enum QuizBuilder {
    /// Groups of kana that beginners mix up. Each group is matched within one script.
    static let confusableGroups: [[String]] = [
        ["シ", "ツ"], ["ソ", "ン"], ["シ", "ン"], ["ツ", "ソ"], ["ぬ", "め"], ["わ", "れ", "ね"], ["は", "ほ"], ["る", "ろ"],
        ["き", "さ", "ち"], ["さ", "ち"], ["こ", "に"], ["い", "り"], ["ク", "ケ", "タ"], ["ウ", "ワ", "フ"], ["ユ", "コ"],
        ["チ", "テ"], ["ノ", "メ"], ["ス", "ヌ"], ["ア", "マ"], ["セ", "サ"], ["あ", "お", "め"], ["う", "ら"],
        ["ま", "も"], ["ね", "れ"], ["ク", "ワ"], ["エ", "ユ"], ["ナ", "メ"], ["ヲ", "ラ"], ["ロ", "コ"],
    ].map { $0.filter { KanaCatalog.character($0) != nil } }.filter { $0.count > 1 }

    static func confusables(of kana: KanaCharacter) -> [KanaCharacter] {
        var seen = Set<String>()
        return confusableGroups.filter { $0.contains(kana.kana) }.flatMap { $0 }
            .filter { $0 != kana.kana && seen.insert($0).inserted }
            .compactMap(KanaCatalog.character)
    }

    /// All look-alike pairs within the given kana, for the "Look-alikes" drill.
    static func confusableSet(in pool: [KanaCharacter]) -> [KanaCharacter] {
        let ids = Set(pool.map(\.kana))
        let picked = confusableGroups.filter { group in group.filter(ids.contains).count >= 2 }.flatMap { $0 }.filter(ids.contains)
        var seen = Set<String>()
        return picked.filter { seen.insert($0).inserted }.compactMap(KanaCatalog.character)
    }

    /// Kana choices for a "hear it, pick it" question: never two kana with the same sound (ず/づ, お/を).
    static func kanaOptions<R: RandomNumberGenerator>(for answer: KanaCharacter, count: Int = 4, using rng: inout R) -> [KanaCharacter] {
        let distractors = pickDistractors(for: answer, count: count - 1, using: &rng) { candidate, chosen in
            candidate.romaji != answer.romaji && !chosen.contains { $0.romaji == candidate.romaji }
        }
        return ([answer] + distractors).shuffled(using: &rng)
    }

    /// Romaji choices for a "see it, name it" question: unique strings, answer included once.
    static func romajiOptions<R: RandomNumberGenerator>(for answer: KanaCharacter, count: Int = 4, using rng: inout R) -> [String] {
        let distractors = pickDistractors(for: answer, count: count - 1, using: &rng) { candidate, chosen in
            candidate.romaji != answer.romaji && !chosen.contains { $0.romaji == candidate.romaji }
        }
        return ([answer.romaji] + distractors.map(\.romaji)).shuffled(using: &rng)
    }

    private static func pickDistractors<R: RandomNumberGenerator>(
        for answer: KanaCharacter, count: Int, using rng: inout R,
        allowed: (KanaCharacter, [KanaCharacter]) -> Bool
    ) -> [KanaCharacter] {
        let sameScript = KanaCatalog.characters(for: answer.script)
        let tiers: [[KanaCharacter]] = [
            confusables(of: answer).shuffled(using: &rng),
            sameScript.filter { $0.kind == answer.kind && $0.row == answer.row }.shuffled(using: &rng),
            sameScript.filter { $0.kind == answer.kind }.shuffled(using: &rng),
            sameScript.shuffled(using: &rng),
        ]
        var chosen: [KanaCharacter] = []
        for tier in tiers {
            for candidate in tier where chosen.count < count && candidate != answer && allowed(candidate, chosen) {
                chosen.append(candidate)
            }
        }
        return chosen
    }
}
