import Foundation
import Observation

/// Runs one session: walks the steps, grades answers, and writes results to the store as they happen
/// (so leaving early never loses work).
@Observable
final class SessionModel {
    enum Feedback: Equatable {
        case none
        case correct
        case wrong(expected: String)
    }

    let kind: SessionKind
    private(set) var steps: [SessionStep]
    private(set) var index = 0
    private(set) var feedback: Feedback = .none
    private(set) var selectedOption: String?
    private(set) var answered = 0
    private(set) var correct = 0
    /// Bumps on every answer, to drive the pulse/shake reaction.
    private(set) var reactionCount = 0
    private(set) var learnedKana: [KanaCharacter] = []

    private var mistakes: [String: Int] = [:]
    private var hinted: Set<String> = []
    private var requeued: Set<String> = []
    private var graded: Set<String> = []
    private let reviewIDs: Set<String>
    private let store: ProgressStore
    private let now: () -> Date

    init(plan: SessionPlan, store: ProgressStore, now: @escaping () -> Date = { .now }) {
        kind = plan.kind
        steps = plan.steps
        reviewIDs = Set(plan.reviewKana.map(\.id))
        self.store = store
        self.now = now
    }

    var current: SessionStep? { steps.indices.contains(index) ? steps[index] : nil }
    var isFinished: Bool { index >= steps.count }
    var progress: Double { steps.isEmpty ? 1 : Double(index) / Double(steps.count) }
    var accuracy: Int { answered == 0 ? 100 : Int((Double(correct) / Double(answered) * 100).rounded()) }
    var isAnswered: Bool { feedback != .none }

    // MARK: Actions

    /// The learner has met a new kana: it enters the review schedule now.
    func finishIntro() {
        guard case .intro(let kana)? = current else { return }
        if case .daily = kind, !store.isLearned(kana) {
            store.introduce(kana, now: now())
            learnedKana.append(kana)
        }
        advance()
    }

    /// Multiple-choice answer (romaji for recognize, glyph for listen).
    func choose(_ option: String) {
        guard !isAnswered, let step = current else { return }
        selectedOption = option
        let expected: String
        switch step {
        case .recognize(let kana, _): expected = kana.romaji
        case .listen(let kana, _): expected = kana.kana
        default: return
        }
        grade(step.kana, correct: option == expected, expected: expected)
    }

    /// Result of a handwriting check.
    func writingResult(correct isCorrect: Bool, usedHint: Bool) {
        guard let step = current, case .write = step else { return }
        if usedHint { hinted.insert(step.kana.id) }
        if isCorrect {
            grade(step.kana, correct: true, expected: step.kana.kana)
        } else {
            // A failed attempt counts as a miss but the learner stays on the canvas to retry.
            mistakes[step.kana.id, default: 0] += 1
            reactionCount += 1
        }
    }

    /// Writing skipped (no pen, on a bus…): no grade, no penalty.
    func skip() {
        feedback = .none
        selectedOption = nil
        advance()
    }

    func next() {
        guard isAnswered else { return }
        advance()
    }

    /// Leaving early: reviews already missed still count as missed, so they come back soon.
    func leave() {
        guard case .daily = kind else { return }
        for (id, count) in mistakes where count > 0 && reviewIDs.contains(id) && !graded.contains(id) {
            guard let kana = KanaCatalog.character(id) else { continue }
            graded.insert(id)
            store.record(kana, grade: .again, now: now())
        }
    }

    // MARK: Grading

    private func grade(_ kana: KanaCharacter, correct isCorrect: Bool, expected: String) {
        answered += 1
        reactionCount += 1
        store.logActivity(now: now())
        if isCorrect {
            correct += 1
            feedback = .correct
        } else {
            mistakes[kana.id, default: 0] += 1
            feedback = .wrong(expected: expected)
            requeueIfNeeded(kana)
        }
        commitIfLastStep(for: kana)
    }

    /// A missed kana comes back once, a few steps later, while it is still fresh.
    private func requeueIfNeeded(_ kana: KanaCharacter) {
        guard !requeued.contains(kana.id) else { return }
        requeued.insert(kana.id)
        var rng = SystemRandomNumberGenerator()
        let retry = SessionPlanner.recognize(kana, using: &rng)
        let position = min(steps.count, index + 3)
        steps.insert(retry, at: position)
    }

    /// Reviews move the schedule once per session, after the kana's last step, using every miss on the way.
    private func commitIfLastStep(for kana: KanaCharacter) {
        guard case .daily = kind, reviewIDs.contains(kana.id), !graded.contains(kana.id) else { return }
        let laterSteps = steps[(index + 1)...].contains { $0.kana.id == kana.id && $0.isGraded }
        guard !laterSteps else { return }
        graded.insert(kana.id)
        let grade = Scheduler.grade(mistakes: mistakes[kana.id] ?? 0, usedHint: hinted.contains(kana.id))
        store.record(kana, grade: grade, now: now())
    }

    private func advance() {
        feedback = .none
        selectedOption = nil
        index += 1
    }
}
