import SwiftUI

@main
struct LearnKanaApp: App {
    init() {
        #if DEBUG
        ScreenshotSupport.prepare()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .fontDesign(.rounded)
                .tint(LingraphDesign.Colors.primary)
                // Short screens stay still; only content that doesn't fit scrolls.
                .scrollBounceBehavior(.basedOnSize)
        }
    }
}

/// The current time, overridable for screenshots.
enum AppClock {
    static var override: Date?
    static var now: Date { override ?? .now }
}

struct RootView: View {
    @AppStorage(Settings.onboarded) private var onboarded = false
    @AppStorage(Settings.preferredScript) private var preferredRaw = KanaScript.hiragana.rawValue
    @AppStorage(Settings.newPerDay) private var newPerDay = 5
    @AppStorage(Settings.includeWriting) private var includeWriting = true
    @State private var launch: SessionLaunch?
    @State private var pendingKana: KanaCharacter?
    @State private var tab = ScreenshotSupport.initialTab

    var body: some View {
        Group {
            if onboarded {
                TabView(selection: $tab) {
                    Tab("Today", systemImage: "sun.max.fill", value: 0) { TodayView(launch: $launch) }
                    Tab("Kana", systemImage: "square.grid.3x3.fill", value: 1) { KanaChartView(launch: $launch) }
                    Tab("Settings", systemImage: "gearshape.fill", value: 2) { SettingsView() }
                }
            } else {
                OnboardingView {
                    onboarded = true
                    if pendingKana != nil { openPendingKana() } else { startFirstLesson() }
                }
            }
        }
        .fullScreenCover(item: $launch, onDismiss: openPendingKana) { item in
            SessionView(model: SessionModel(plan: item.plan, store: .shared), onKeepGoing: keepGoingAction(for: item))
        }
        .task { ScreenshotSupport.presentIfNeeded(&launch) }
        .onOpenURL { url in
            guard let kana = KanaLink.character(from: url) else { return }
            pendingKana = kana
            openPendingKana()
        }
    }

    private func openPendingKana() {
        guard onboarded, launch == nil, let kana = pendingKana else { return }
        pendingKana = nil
        let plan = SessionPlan(kind: .practice(.write), steps: [.write(kana, trace: true)], newKana: [], reviewKana: [kana])
        launch = SessionLaunch(plan: plan)
    }

    private func startFirstLesson() {
        var rng = SystemRandomNumberGenerator()
        let plan = SessionPlanner.daily(store: .shared, now: AppClock.now, newPerDay: newPerDay,
                                        preferred: KanaScript(rawValue: preferredRaw) ?? .hiragana,
                                        includeWriting: includeWriting, using: &rng)
        guard !plan.isEmpty else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(300))
            launch = SessionLaunch(plan: plan)
        }
    }

    /// "Practice a bit more": a short reading round over what is already learned.
    private func keepGoingAction(for item: SessionLaunch) -> (() -> Void)? {
        let pool = KanaCatalog.all.filter(ProgressStore.shared.isLearned)
        guard pool.count >= 4 else { return nil }
        return {
            var rng = SystemRandomNumberGenerator()
            let plan = SessionPlanner.practice(mode: .recognize, pool: pool, using: &rng)
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(450))
                launch = SessionLaunch(plan: plan)
            }
        }
    }
}
