import Foundation
import Observation

/// Everything the learner has done, kept on device in UserDefaults.
@Observable
final class ProgressStore {
    struct Snapshot: Codable, Equatable {
        var cards: [String: ReviewCard] = [:]
        /// Reviews answered per study day ("yyyy-MM-dd").
        var activity: [String: Int] = [:]
    }

    static let shared = ProgressStore()

    private(set) var snapshot: Snapshot
    private let defaults: UserDefaults
    private let storageKey = "lingraph.progress.v2"
    static let legacyKey = "kana_progress"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(Snapshot.self, from: data) {
            snapshot = decoded
        } else {
            snapshot = Self.migrateLegacy(from: defaults, now: .now)
        }
    }

    // MARK: Reading

    var cards: [String: ReviewCard] { snapshot.cards }
    var activeDays: Set<String> { Set(snapshot.activity.filter { $0.value > 0 }.keys) }

    func card(for kana: KanaCharacter) -> ReviewCard? { snapshot.cards[kana.id] }
    func isLearned(_ kana: KanaCharacter) -> Bool { snapshot.cards[kana.id] != nil }

    func dueCards(at date: Date) -> [ReviewCard] {
        snapshot.cards.values.filter { $0.isDue(at: date) }.sorted { $0.due < $1.due }
    }

    func learnedCount(in kana: [KanaCharacter]) -> Int { kana.filter(isLearned).count }
    func masteredCount(in kana: [KanaCharacter]) -> Int { kana.filter { card(for: $0)?.isMastered == true }.count }

    func introducedCount(on date: Date, calendar: Calendar = .current) -> Int {
        snapshot.cards.values.filter { calendar.isDate($0.introduced, inSameDayAs: date) }.count
    }

    func reviewsAnswered(on date: Date) -> Int { snapshot.activity[StudyDay.key(for: date)] ?? 0 }
    func streak(today: Date) -> Int { StudyDay.currentStreak(activeDays: activeDays, today: today) }
    var hasStarted: Bool { !snapshot.cards.isEmpty || !snapshot.activity.isEmpty }

    /// Kana not learned yet, in teaching order, starting with the preferred script.
    func nextNewKana(limit: Int, preferred: KanaScript) -> [KanaCharacter] {
        let order = preferred == .hiragana ? [KanaScript.hiragana, .katakana] : [.katakana, .hiragana]
        let path = order.flatMap { KanaCatalog.units(for: $0) }.flatMap(\.kana)
        return Array(path.filter { !isLearned($0) }.prefix(limit))
    }

    // MARK: Writing

    func introduce(_ kana: KanaCharacter, now: Date = .now) {
        guard snapshot.cards[kana.id] == nil else { return }
        snapshot.cards[kana.id] = Scheduler.introduce(kana.id, now: now)
        save()
    }

    func record(_ kana: KanaCharacter, grade: ReviewGrade, now: Date = .now) {
        let card = snapshot.cards[kana.id] ?? Scheduler.introduce(kana.id, now: now)
        snapshot.cards[kana.id] = Scheduler.review(card, grade: grade, now: now)
        save()
    }

    func logActivity(answers: Int = 1, now: Date = .now) {
        guard answers > 0 else { return }
        snapshot.activity[StudyDay.key(for: now), default: 0] += answers
        save()
    }

    func reset() {
        snapshot = Snapshot()
        defaults.removeObject(forKey: Self.legacyKey)
        save()
    }

    /// Replaces everything, for screenshots and previews.
    func replace(with snapshot: Snapshot) {
        self.snapshot = snapshot
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: storageKey)
        }
    }

    // MARK: Migration from 1.0

    /// 1.0 stored one practice state per kana. Recalled kana start in box 2; the rest are due now.
    static func migrateLegacy(from defaults: UserDefaults, now: Date) -> Snapshot {
        guard let data = defaults.data(forKey: legacyKey),
              let legacy = try? JSONDecoder().decode([String: String].self, from: data) else { return Snapshot() }
        var snapshot = Snapshot()
        for (kana, state) in legacy where KanaCatalog.character(kana) != nil && state != "new" {
            var card = Scheduler.introduce(kana, now: now)
            if state == "recalled" {
                card.box = 2
                card.due = now.addingTimeInterval(Scheduler.interval(for: 2))
            } else {
                card.due = now
            }
            snapshot.cards[kana] = card
        }
        return snapshot
    }
}
