import Foundation

/// App Store screenshots: sample progress and a starting scene, chosen with launch arguments.
/// Only active in Debug builds; Release ignores every argument.
enum ScreenshotSupport {
    /// `-screenshotScene today|intro|trace|quiz|listen|chart|settings`, and `-screenshotKana こ` for intro and trace
    static var scene: String? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "screenshotScene")
        #else
        nil
        #endif
    }

    static var initialTab: Int {
        switch scene {
        case "chart": 1
        case "settings": 2
        default: 0
        }
    }

    static func prepare() {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "screenshotSamples") else { return }
        let now = Date.now
        AppClock.override = now
        var snapshot = ProgressStore.Snapshot()
        let hiragana = KanaCatalog.characters(for: .hiragana, kind: .basic)
        for (index, kana) in hiragana.prefix(28).enumerated() {
            var card = Scheduler.introduce(kana.id, now: now.addingTimeInterval(-Double(30 - index) * 86_400))
            card.box = index < 14 ? 5 + index % 3 : 1 + index % 4
            card.reps = card.box + 2
            card.due = index % 4 == 0 ? now.addingTimeInterval(-3600) : now.addingTimeInterval(Double(index % 6 + 1) * 86_400)
            snapshot.cards[kana.id] = card
        }
        let calendar = Calendar.current
        for offset in 1...11 where offset != 6 {
            if let day = calendar.date(byAdding: .day, value: -offset, to: now) {
                snapshot.activity[StudyDay.key(for: day)] = 20
            }
        }
        ProgressStore.shared.replace(with: snapshot)
        UserDefaults.standard.set(true, forKey: Settings.onboarded)
        #endif
    }

    static func presentIfNeeded(_ launch: inout SessionLaunch?) {
        #if DEBUG
        guard let scene, launch == nil else { return }
        var rng = SeededGenerator(seed: 7)
        let kana = UserDefaults.standard.string(forKey: "screenshotKana").flatMap(KanaCatalog.character) ?? KanaCatalog.character("ね")!
        let steps: [SessionStep]
        switch scene {
        case "intro": steps = [.intro(kana), .recognize(kana, options: ["ne", "re", "wa", "nu"])]
        case "trace": steps = [.write(kana, trace: true), .intro(kana)]
        case "quiz": steps = [.recognize(KanaCatalog.character("ぬ")!, options: ["me", "nu", "ne", "no"]), .intro(kana)]
        case "listen": steps = [SessionPlanner.listen(KanaCatalog.character("さ")!, using: &rng), .intro(kana)]
        default: return
        }
        launch = SessionLaunch(plan: SessionPlan(kind: .practice(.recognize), steps: steps, newKana: [], reviewKana: []))
        #endif
    }
}
