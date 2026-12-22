import Foundation

/// How well a kana was remembered in one review.
enum ReviewGrade: String, Codable, Sendable {
    case again, hard, good, easy
}

/// The memory state of one kana: a Leitner box (1–7) and the next due date.
struct ReviewCard: Codable, Equatable, Sendable {
    var kanaID: String
    var box: Int
    var due: Date
    var reps: Int
    var lapses: Int
    var introduced: Date
    var lastReviewed: Date?

    static let maxBox = 7
    /// From this box on, a kana counts as mastered.
    static let masteredBox = 5

    var isMastered: Bool { box >= Self.masteredBox }
    /// 0…1, for strength rings.
    var strength: Double { Double(box) / Double(Self.maxBox) }

    func isDue(at date: Date) -> Bool { due <= date }
}

/// Spaced-repetition rules. Kept small and predictable: 92–208 items do not need a full FSRS model.
enum Scheduler {
    /// Days until the next review, per box (index 0 unused).
    static let intervals: [Double] = [0, 1, 2, 4, 7, 15, 30, 60]
    /// A lapse comes back quickly, while the memory is fresh.
    static let relearnDelay: TimeInterval = 10 * 60
    /// Reviews may come a little early, so a daily habit at a similar time always finds its cards.
    static let earlySlack: TimeInterval = 4 * 3600

    static func introduce(_ kanaID: String, now: Date) -> ReviewCard {
        ReviewCard(kanaID: kanaID, box: 1, due: now.addingTimeInterval(interval(for: 1)), reps: 0, lapses: 0,
                   introduced: now, lastReviewed: now)
    }

    static func review(_ card: ReviewCard, grade: ReviewGrade, now: Date) -> ReviewCard {
        var next = card
        next.reps += 1
        next.lastReviewed = now
        switch grade {
        case .again:
            next.box = 1
            next.lapses += 1
            next.due = now.addingTimeInterval(relearnDelay)
        case .hard:
            next.box = max(1, card.box)
            next.due = now.addingTimeInterval(max(relearnDelay, interval(for: next.box) * 0.5))
        case .good:
            next.box = min(ReviewCard.maxBox, card.box + 1)
            next.due = now.addingTimeInterval(interval(for: next.box))
        case .easy:
            next.box = min(ReviewCard.maxBox, card.box + 2)
            next.due = now.addingTimeInterval(interval(for: next.box))
        }
        return next
    }

    static func interval(for box: Int) -> TimeInterval {
        let days = intervals[min(max(box, 1), ReviewCard.maxBox)]
        return days * 86_400 - earlySlack
    }

    /// One session's outcome for a kana: any miss means it slipped; a hint means it was shaky.
    static func grade(mistakes: Int, usedHint: Bool) -> ReviewGrade {
        if mistakes > 0 { return .again }
        if usedHint { return .hard }
        return .good
    }
}
