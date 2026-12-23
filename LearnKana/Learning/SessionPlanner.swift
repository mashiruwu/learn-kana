import Foundation

/// One screen inside a session.
enum SessionStep: Identifiable, Hashable {
    /// Meet a new kana: glyph, sound, mnemonic.
    case intro(KanaCharacter)
    /// See the kana, pick its romaji.
    case recognize(KanaCharacter, options: [String])
    /// Hear the kana, pick the glyph.
    case listen(KanaCharacter, options: [KanaCharacter])
    /// Write the kana by hand; `trace` shows a faint guide.
    case write(KanaCharacter, trace: Bool)

    var kana: KanaCharacter {
        switch self {
        case .intro(let kana), .recognize(let kana, _), .listen(let kana, _), .write(let kana, _): kana
        }
    }

    var id: String {
        switch self {
        case .intro(let kana): "intro-\(kana.id)"
        case .recognize(let kana, _): "recognize-\(kana.id)"
        case .listen(let kana, _): "listen-\(kana.id)"
        case .write(let kana, let trace): "write-\(kana.id)-\(trace)"
        }
    }

    var isGraded: Bool {
        if case .intro = self { return false }
        return true
    }
}

/// What a session is for: it decides whether answers move the SRS schedule.
enum SessionKind: Hashable {
    /// Due reviews plus today's new kana. Updates the schedule.
    case daily
    /// Free practice in one mode. Counts for the streak, leaves the schedule alone.
    case practice(PracticeMode)
}

enum PracticeMode: String, CaseIterable, Identifiable, Hashable {
    case recognize, listen, write, lookAlikes
    var id: String { rawValue }
}

struct SessionPlan: Equatable {
    var kind: SessionKind
    var steps: [SessionStep]
    var newKana: [KanaCharacter]
    var reviewKana: [KanaCharacter]

    var isEmpty: Bool { steps.isEmpty }
}

enum SessionPlanner {
    static let reviewLimit = 15

    /// Today's session: due reviews first (oldest first), then new kana.
    static func daily<R: RandomNumberGenerator>(
        store: ProgressStore, now: Date, newPerDay: Int, preferred: KanaScript, includeWriting: Bool, using rng: inout R
    ) -> SessionPlan {
        let due = store.dueCards(at: now).prefix(reviewLimit).compactMap { KanaCatalog.character($0.kanaID) }
        let remainingNew = max(0, newPerDay - store.introducedCount(on: now))
        let fresh = store.nextNewKana(limit: remainingNew, preferred: preferred)

        var steps: [SessionStep] = []
        steps += fresh.map { .intro($0) }
        steps += fresh.shuffled(using: &rng).map { recognize($0, using: &rng) }
        if includeWriting { steps += fresh.map { .write($0, trace: true) } }

        for kana in due.shuffled(using: &rng) {
            let reps = store.card(for: kana)?.reps ?? 0
            steps.append(reviewStep(for: kana, rotation: reps, includeWriting: includeWriting, using: &rng))
        }
        return SessionPlan(kind: .daily, steps: steps, newKana: fresh, reviewKana: Array(due))
    }

    /// A short free-practice round over kana the learner already knows (or the given pool).
    static func practice<R: RandomNumberGenerator>(
        mode: PracticeMode, pool: [KanaCharacter], count: Int = 10, using rng: inout R
    ) -> SessionPlan {
        let source = mode == .lookAlikes ? QuizBuilder.confusableSet(in: pool) : pool
        let picked = Array(source.shuffled(using: &rng).prefix(count))
        let steps: [SessionStep] = picked.map { kana in
            switch mode {
            case .recognize, .lookAlikes: recognize(kana, using: &rng)
            case .listen: listen(kana, using: &rng)
            case .write: .write(kana, trace: false)
            }
        }
        return SessionPlan(kind: .practice(mode), steps: steps, newKana: [], reviewKana: picked)
    }

    /// Writing practice for someone who hasn't learned enough kana yet: trace the first ones of a script.
    static func firstTraces(script: KanaScript, count: Int = 5) -> SessionPlan {
        let picked = Array(KanaCatalog.characters(for: script, kind: .basic).prefix(count))
        return SessionPlan(kind: .practice(.write), steps: picked.map { .write($0, trace: true) }, newKana: [], reviewKana: picked)
    }

    /// Reviews rotate between reading, listening and writing so each kana is met from every side.
    static func reviewStep<R: RandomNumberGenerator>(
        for kana: KanaCharacter, rotation: Int, includeWriting: Bool, using rng: inout R
    ) -> SessionStep {
        let modes = includeWriting ? 3 : 2
        switch rotation % modes {
        case 0: return recognize(kana, using: &rng)
        case 1: return listen(kana, using: &rng)
        default: return .write(kana, trace: false)
        }
    }

    static func recognize<R: RandomNumberGenerator>(_ kana: KanaCharacter, using rng: inout R) -> SessionStep {
        .recognize(kana, options: QuizBuilder.romajiOptions(for: kana, using: &rng))
    }

    static func listen<R: RandomNumberGenerator>(_ kana: KanaCharacter, using rng: inout R) -> SessionStep {
        .listen(kana, options: QuizBuilder.kanaOptions(for: kana, using: &rng))
    }
}

/// A deterministic generator for tests and screenshots.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE5_E9B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
