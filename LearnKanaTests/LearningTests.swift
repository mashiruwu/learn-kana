import Foundation
import Testing
@testable import LearnKana

private let start = Date(timeIntervalSince1970: 1_800_000_000)

private func freshDefaults() -> UserDefaults {
    let name = "lingraph.tests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return defaults
}

@Suite("Kana catalog")
struct CatalogTests {
    @Test func sizes() {
        #expect(KanaCatalog.characters(for: .hiragana, kind: .basic).count == 46)
        #expect(KanaCatalog.characters(for: .hiragana, kind: .dakuten).count == 25)
        #expect(KanaCatalog.characters(for: .hiragana, kind: .combo).count == 33)
        #expect(KanaCatalog.all.count == 208)
        #expect(Set(KanaCatalog.all.map(\.id)).count == 208, "ids must be unique")
    }

    @Test func katakanaIsDerivedCorrectly() {
        #expect(KanaCatalog.toKatakana("あ") == "ア")
        #expect(KanaCatalog.toKatakana("きゃ") == "キャ")
        #expect(KanaCatalog.character("ン")?.romaji == "n")
        #expect(KanaCatalog.character("ヲ")?.strokes == 3)
        #expect(KanaCatalog.character("ガ")?.strokes == 4) // カ (2) + dakuten (2)
    }

    @Test func counterpartAndBase() {
        let ka = KanaCatalog.character("か")!
        #expect(KanaCatalog.counterpart(of: ka)?.kana == "カ")
        #expect(KanaContent.baseKana(of: KanaCatalog.character("が")!)?.kana == "か")
        #expect(KanaContent.baseKana(of: KanaCatalog.character("ぱ")!)?.kana == "は")
        #expect(KanaContent.baseKana(of: KanaCatalog.character("ブ")!)?.kana == "フ")
    }

    @Test func unitsCoverEveryKanaOnce() {
        for script in KanaScript.allCases {
            let ids = KanaCatalog.units(for: script).flatMap(\.kana).map(\.id)
            #expect(ids.count == 104)
            #expect(Set(ids) == Set(KanaCatalog.characters(for: script).map(\.id)))
        }
        #expect(KanaCatalog.units(for: .hiragana).first?.kana.map(\.kana) == ["あ", "い", "う", "え", "お"])
    }

    @Test func kanaOfTheDayCyclesThroughAllBasics() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo")!
        let days = (0..<92).map { KanaCatalog.kanaOfTheDay(for: start.addingTimeInterval(Double($0) * 86_400), calendar: calendar).id }
        #expect(Set(days).count == 92)
        let morning = KanaCatalog.kanaOfTheDay(for: start, calendar: calendar)
        let evening = KanaCatalog.kanaOfTheDay(for: calendar.startOfDay(for: start).addingTimeInterval(23 * 3600), calendar: calendar)
        #expect(morning == evening, "stable through the day")
    }

    @Test func bundledContentCoversBasics() {
        let content = KanaContent(bundle: Bundle(for: BundleToken.self))
        let appContent = KanaContent.shared
        let source = content.entry(for: "あ") != nil ? content : appContent
        for kana in KanaCatalog.basic {
            #expect(source.entry(for: kana.kana) != nil, "missing content for \(kana.kana)")
            #expect(source.mnemonic(for: kana, language: "pt-BR")?.isEmpty == false)
        }
        #expect(KanaContent.ruleHint(for: KanaCatalog.character("きゃ")!) != nil)
    }
}

private final class BundleToken {}

@Suite("Spaced repetition")
struct SchedulerTests {
    @Test func introduceStartsInBoxOne() {
        let card = Scheduler.introduce("あ", now: start)
        #expect(card.box == 1)
        #expect(card.due == start.addingTimeInterval(86_400 - Scheduler.earlySlack))
        #expect(!card.isDue(at: start))
    }

    @Test func goodClimbsAndIntervalsGrow() {
        var card = Scheduler.introduce("あ", now: start)
        var previousGap: TimeInterval = 0
        var now = start
        for expectedBox in 2...ReviewCard.maxBox {
            now = card.due
            card = Scheduler.review(card, grade: .good, now: now)
            #expect(card.box == expectedBox)
            let gap = card.due.timeIntervalSince(now)
            #expect(gap > previousGap)
            previousGap = gap
        }
        card = Scheduler.review(card, grade: .good, now: card.due)
        #expect(card.box == ReviewCard.maxBox, "capped")
        #expect(card.isMastered)
    }

    @Test func againResetsAndComesBackSoon() {
        var card = Scheduler.introduce("あ", now: start)
        card.box = 5
        let next = Scheduler.review(card, grade: .again, now: start)
        #expect(next.box == 1)
        #expect(next.lapses == 1)
        #expect(next.due == start.addingTimeInterval(Scheduler.relearnDelay))
    }

    @Test func hardKeepsBoxWithShorterWait() {
        var card = Scheduler.introduce("あ", now: start)
        card.box = 4
        let next = Scheduler.review(card, grade: .hard, now: start)
        #expect(next.box == 4)
        #expect(next.due < start.addingTimeInterval(Scheduler.interval(for: 4)))
        #expect(Scheduler.review(card, grade: .easy, now: start).box == 6)
    }

    @Test func gradingFromSessionOutcome() {
        #expect(Scheduler.grade(mistakes: 0, usedHint: false) == .good)
        #expect(Scheduler.grade(mistakes: 0, usedHint: true) == .hard)
        #expect(Scheduler.grade(mistakes: 1, usedHint: false) == .again)
    }
}

@Suite("Streaks")
struct StreakTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func days(_ offsets: [Int]) -> Set<String> {
        Set(offsets.map { StudyDay.key(for: start.addingTimeInterval(Double(-$0) * 86_400), calendar: calendar) })
    }

    @Test func streakCountsBackFromToday() {
        #expect(StudyDay.currentStreak(activeDays: days([0, 1, 2]), today: start, calendar: calendar) == 3)
    }

    @Test func todayNotDoneYetDoesNotBreakIt() {
        #expect(StudyDay.currentStreak(activeDays: days([1, 2, 3, 4]), today: start, calendar: calendar) == 4)
    }

    @Test func gapEndsIt() {
        #expect(StudyDay.currentStreak(activeDays: days([2, 3]), today: start, calendar: calendar) == 0)
        #expect(StudyDay.currentStreak(activeDays: [], today: start, calendar: calendar) == 0)
    }

    @Test func longestAndWeek() {
        #expect(StudyDay.longestStreak(activeDays: days([0, 1, 5, 6, 7, 8]), calendar: calendar) == 4)
        let week = StudyDay.week(activeDays: days([0, 2]), today: start, calendar: calendar)
        #expect(week.count == 7)
        #expect(week.last?.active == true)
        #expect(week[4].active == true)
        #expect(week[5].active == false)
    }
}

@Suite("Quiz choices")
struct QuizTests {
    @Test func romajiOptionsAreUniqueAndContainAnswer() {
        var rng = SeededGenerator(seed: 1)
        for kana in KanaCatalog.all {
            let options = QuizBuilder.romajiOptions(for: kana, using: &rng)
            #expect(options.count == 4)
            #expect(Set(options).count == 4, "duplicate romaji for \(kana.kana): \(options)")
            #expect(options.filter { $0 == kana.romaji }.count == 1)
        }
    }

    @Test func listeningNeverOffersTwoSameSounds() {
        var rng = SeededGenerator(seed: 2)
        for kana in KanaCatalog.all {
            let options = QuizBuilder.kanaOptions(for: kana, using: &rng)
            #expect(options.contains(kana))
            #expect(Set(options.map(\.romaji)).count == options.count, "\(kana.kana): \(options.map(\.kana))")
            #expect(options.allSatisfy { $0.script == kana.script })
        }
    }

    @Test func lookAlikesComeFirst() {
        var rng = SeededGenerator(seed: 3)
        let shi = KanaCatalog.character("シ")!
        let options = QuizBuilder.kanaOptions(for: shi, using: &rng).map(\.kana)
        #expect(options.contains("ツ"))
        #expect(QuizBuilder.confusableSet(in: KanaCatalog.characters(for: .katakana)).map(\.kana).contains("ソ"))
        #expect(QuizBuilder.confusableSet(in: [shi]).isEmpty)
    }
}

@Suite("Progress and sessions")
struct SessionTests {
    @Test func dailyPlanIntroducesNewKanaInOrder() {
        let store = ProgressStore(defaults: freshDefaults())
        var rng = SeededGenerator(seed: 4)
        let plan = SessionPlanner.daily(store: store, now: start, newPerDay: 5, preferred: .hiragana, includeWriting: true, using: &rng)
        #expect(plan.newKana.map(\.kana) == ["あ", "い", "う", "え", "お"])
        #expect(plan.reviewKana.isEmpty)
        #expect(plan.steps.count == 15) // intro + read + trace per kana
        if case .intro(let first) = plan.steps.first { #expect(first.kana == "あ") } else { Issue.record("starts with intro") }
    }

    @Test func dailyPlanRespectsTodaysNewLimitAndDueReviews() {
        let store = ProgressStore(defaults: freshDefaults())
        for kana in KanaCatalog.characters(for: .hiragana).prefix(3) { store.introduce(kana, now: start) }
        var rng = SeededGenerator(seed: 5)
        let sameDay = SessionPlanner.daily(store: store, now: start.addingTimeInterval(60), newPerDay: 5, preferred: .hiragana, includeWriting: false, using: &rng)
        #expect(sameDay.newKana.count == 2)
        #expect(sameDay.reviewKana.isEmpty)
        let nextDay = SessionPlanner.daily(store: store, now: start.addingTimeInterval(86_400), newPerDay: 5, preferred: .katakana, includeWriting: false, using: &rng)
        #expect(nextDay.reviewKana.count == 3)
        #expect(nextDay.newKana.first?.kana == "ア")
    }

    @Test func sessionCommitsReviewGradesAndRequeuesMisses() {
        let store = ProgressStore(defaults: freshDefaults())
        let a = KanaCatalog.character("あ")!
        let i = KanaCatalog.character("い")!
        store.introduce(a, now: start)
        store.introduce(i, now: start)
        let reviewTime = start.addingTimeInterval(86_400)
        let plan = SessionPlan(kind: .daily,
                               steps: [.recognize(a, options: ["a", "o", "e", "u"]), .recognize(i, options: ["i", "ri", "ni", "ki"])],
                               newKana: [], reviewKana: [a, i])
        let session = SessionModel(plan: plan, store: store, now: { reviewTime })
        session.choose("o") // wrong
        #expect(session.feedback == .wrong(expected: "a"))
        #expect(session.steps.count == 3, "missed kana comes back once")
        #expect(store.card(for: a)?.box == 1 && store.card(for: a)?.reps == 0, "not committed until its retry")
        session.next()
        session.choose("i")
        #expect(store.card(for: i)?.box == 2)
        session.next()
        session.choose("a")
        #expect(store.card(for: a)?.lapses == 1, "the earlier miss still counts")
        session.next()
        #expect(session.isFinished)
        #expect(session.accuracy == 67)
        #expect(store.reviewsAnswered(on: reviewTime) == 3)
    }

    @Test func practiceDoesNotMoveTheSchedule() {
        let store = ProgressStore(defaults: freshDefaults())
        let a = KanaCatalog.character("あ")!
        store.introduce(a, now: start)
        let before = store.card(for: a)
        var rng = SeededGenerator(seed: 6)
        let plan = SessionPlanner.practice(mode: .recognize, pool: [a], using: &rng)
        let session = SessionModel(plan: plan, store: store, now: { start })
        session.choose("a")
        #expect(store.card(for: a) == before)
        #expect(store.reviewsAnswered(on: start) == 1, "still counts for the streak")
    }

    @Test func introStepAddsCardAndLeavingRecordsMisses() {
        let store = ProgressStore(defaults: freshDefaults())
        let a = KanaCatalog.character("あ")!
        let ka = KanaCatalog.character("か")!
        store.introduce(ka, now: start)
        let plan = SessionPlan(kind: .daily, steps: [.intro(a), .recognize(ka, options: ["ka", "ki", "ku", "ke"])], newKana: [a], reviewKana: [ka])
        let session = SessionModel(plan: plan, store: store, now: { start.addingTimeInterval(86_400) })
        session.finishIntro()
        #expect(store.isLearned(a))
        #expect(session.learnedKana == [a])
        session.choose("ki")
        session.leave()
        #expect(store.card(for: ka)?.lapses == 1)
    }

    @Test func legacyProgressMigrates() throws {
        let defaults = freshDefaults()
        let legacy = ["あ": "recalled", "い": "needsReview", "う": "new", "x": "recalled"]
        defaults.set(try JSONEncoder().encode(legacy), forKey: ProgressStore.legacyKey)
        let store = ProgressStore(defaults: defaults)
        #expect(store.cards.count == 2)
        #expect(store.cards["あ"]?.box == 2)
        #expect(store.cards["い"]?.isDue(at: .now) == true)
    }

    @Test func persistsAcrossInstances() {
        let defaults = freshDefaults()
        let store = ProgressStore(defaults: defaults)
        store.introduce(KanaCatalog.character("あ")!, now: start)
        store.logActivity(now: start)
        let reloaded = ProgressStore(defaults: defaults)
        #expect(reloaded.cards.count == 1)
        #expect(reloaded.reviewsAnswered(on: start) == 1)
        reloaded.reset()
        #expect(ProgressStore(defaults: defaults).cards.isEmpty)
    }
}

@Suite("Handwriting matcher")
struct MatcherTests {
    private let matcher = StrokeOrder.matcher

    /// A steady but human hand: slanted, uneven proportions, each stroke a little off.
    private nonisolated func handwritten(_ strokes: [[CGPoint]], wobble: CGFloat = 0.025) -> [[CGPoint]] {
        strokes.enumerated().map { index, stroke in
            let shift: CGFloat = index.isMultiple(of: 2) ? wobble : -wobble
            return stroke.map { p in
                CGPoint(x: 40 + 220 * (p.x * 1.08 + 0.1 * (p.y - 0.5) + shift), y: 90 + 220 * (p.y * 0.94 - shift + 0.05 * p.x))
            }
        }
    }

    /// Split by script and style so the parts run side by side.
    @Test(arguments: KanaScript.allCases, [false, true])
    nonisolated func readsEveryKana(script: KanaScript, brush: Bool) async {
        let kana = await MainActor.run { KanaCatalog.all.filter { $0.script == script }.map(\.kana) }
        let matcher = StrokeOrder.matcher
        for kana in kana {
            let reference = brush ? StrokeOrder.brushReference(for: kana) : StrokeOrder.reference(for: kana)
            #expect(!reference.isEmpty && reference.count == StrokeOrder.reference(for: kana).count)
            #expect(matcher.evaluate(reference, target: kana, lenient: false).isMatch, "\(kana) as shown")
            // The two kana of a yōon are half size, so the hand is as steady in proportion.
            let wobble: CGFloat = kana.count > 1 ? 0.01 : 0.025
            #expect(matcher.evaluate(handwritten(reference, wobble: wobble), target: kana).isMatch, "\(kana) by hand")
        }
    }

    @Test func refusesOtherKana() {
        for (drawn, asked) in [("め", "ぬ"), ("は", "ば"), ("ば", "ぱ"), ("ね", "れ"), ("さ", "き"), ("シ", "ツ"), ("ソ", "ン"), ("ア", "マ"), ("く", "し")] {
            let outcome = matcher.evaluate(handwritten(StrokeOrder.reference(for: drawn)), target: asked)
            #expect(!outcome.isMatch, "\(drawn) isn't \(asked)")
            #expect(outcome.closest == drawn)
        }
    }

    @Test func acceptsJoinedStrokesAndRefusesScribbles() {
        let ki = StrokeOrder.reference(for: "き")
        let joined = Array(ki.dropLast(2)) + [ki[ki.count - 2] + ki[ki.count - 1]]
        #expect(matcher.evaluate(joined, target: "き").isMatch)
        let scribble = (0..<40).map { CGPoint(x: $0.isMultiple(of: 2) ? 0.1 : 0.9, y: Double($0) / 40) }
        for kana in ["あ", "き", "の", "ま"] { #expect(!matcher.evaluate([scribble], target: kana).isMatch) }
        #expect(!matcher.evaluate([], target: "あ").isMatch)
    }
}
