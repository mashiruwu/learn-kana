import SwiftUI

private typealias D = LingraphDesign

/// A session to present full screen.
struct SessionLaunch: Identifiable {
    let id = UUID()
    let plan: SessionPlan
    var keepGoing: SessionPlan?
}

struct TodayView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Binding var launch: SessionLaunch?
    @State private var detailKana: KanaCharacter?
    @AppStorage(Settings.preferredScript) private var preferredRaw = KanaScript.hiragana.rawValue
    @AppStorage(Settings.newPerDay) private var newPerDay = 5
    @AppStorage(Settings.includeWriting) private var includeWriting = true
    private let store = ProgressStore.shared

    private var preferred: KanaScript { KanaScript(rawValue: preferredRaw) ?? .hiragana }
    private var now: Date { AppClock.now }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: D.Spacing.section) {
                    header
                    hero.entrance(0)
                    WeekStrip(store: store, today: now).entrance(1)
                    kanaOfTheDay.entrance(2)
                    practice.entrance(3)
                    path.entrance(4)
                }
                .padding(.horizontal, D.Spacing.screenHorizontal)
                .padding(.bottom, D.Spacing.section)
                .readableColumn()
            }
            .statusBarBacking(D.Colors.background)
            .background(D.Colors.background)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $detailKana) { kana in KanaDetailView(kana: kana, launch: $launch) }
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(greeting).font(D.Typography.subheadline).foregroundStyle(D.Colors.labelSecondary)
                Text("Today").font(D.Typography.largeTitle).foregroundStyle(D.Colors.label).accessibilityAddTraits(.isHeader)
            }
            Spacer()
            StreakPill(days: store.streak(today: now), practicedToday: store.reviewsAnswered(on: now) > 0)
        }
        .padding(.top, D.Spacing.medium)
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: now)
        if hour < 12 { return String(localized: "Good morning") }
        if hour < 18 { return String(localized: "Good afternoon") }
        return String(localized: "Good evening")
    }

    // MARK: Hero

    private var dailyPlan: SessionPlan {
        var rng = SystemRandomNumberGenerator()
        return SessionPlanner.daily(store: store, now: now, newPerDay: newPerDay, preferred: preferred,
                                    includeWriting: includeWriting, using: &rng)
    }

    @ViewBuilder private var hero: some View {
        let plan = dailyPlan
        if plan.isEmpty {
            VStack(spacing: 0) {
                StateView(kind: .empty, title: String(localized: "All caught up!"),
                          message: allDoneMessage,
                          actionTitle: store.cards.count >= 4 ? String(localized: "Practice anyway") : nil,
                          action: { startPractice(.recognize) })
            }
            .surfaceCard(radius: D.Radius.largeTile)
        } else {
            let glyphs = (plan.newKana + plan.reviewKana).map(\.kana)
            VStack(alignment: .leading, spacing: 0) {
                TodayArtwork(glyphs: glyphs.isEmpty ? [preferred.sample] : glyphs).frame(height: 148)
                VStack(alignment: .leading, spacing: D.Spacing.medium) {
                    Text(store.hasStarted ? "Today's session" : "Your first lesson")
                        .font(D.Typography.screenTitle).foregroundStyle(D.Colors.label)
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: D.Spacing.medium) { planFacts(plan) }.lineLimit(1)
                        VStack(alignment: .leading, spacing: D.Spacing.xSmall) { planFacts(plan) }
                    }
                    .font(D.Typography.footnote.weight(.semibold))
                    .foregroundStyle(D.Colors.labelSecondary)
                    Button(store.hasStarted ? "Start session" : "Start learning") { launch = SessionLaunch(plan: plan) }
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.top, D.Spacing.xSmall)
                }
                .padding(D.Spacing.xLarge)
            }
            .background(D.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: D.Radius.largeTile, style: .continuous))
            .lingraphElevation()
        }
    }

    @ViewBuilder private func planFacts(_ plan: SessionPlan) -> some View {
        Group {
            if !plan.reviewKana.isEmpty { fact("\(plan.reviewKana.count) reviews", "arrow.triangle.2.circlepath") }
            if !plan.newKana.isEmpty { fact("\(plan.newKana.count) new kana", "sparkles") }
            fact("About \(max(1, plan.steps.count * 12 / 60)) min", "clock")
        }
    }

    private func fact(_ text: LocalizedStringKey, _ icon: String) -> some View {
        HStack(spacing: D.Spacing.xSmall) {
            Image(systemName: icon).foregroundStyle(D.Colors.primary).accessibilityHidden(true)
            Text(text)
        }
    }

    private var allDoneMessage: String {
        if store.nextNewKana(limit: 1, preferred: preferred).isEmpty {
            return String(localized: "You've met every kana. Reviews will show up here when they're due.")
        }
        return String(localized: "You've done today's reviews and new kana. Come back tomorrow, or practice freely below.")
    }

    // MARK: Kana of the day

    private var kanaOfTheDay: some View {
        let kana = KanaCatalog.kanaOfTheDay(for: now)
        return VStack(alignment: .leading, spacing: D.Spacing.small) {
            SectionHeader(title: "Kana of the day")
            Button { detailKana = kana } label: {
                CompactRow(title: "\(kana.kana) · \(kana.romaji)",
                           detail: KanaContent.shared.example(for: kana).map { "\($0.word) — \($0.meaning)" } ?? kana.script.title,
                           glyph: kana.kana, tint: D.Illustration.tint(for: kana.id)) {
                    Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(D.Colors.labelTertiary)
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Shows the mnemonic and example word"))
        }
    }

    // MARK: Practice

    private var learnedPool: [KanaCharacter] { KanaCatalog.all.filter(store.isLearned) }

    private var practice: some View {
        let pool = learnedPool
        let enabled = pool.count >= 4
        return VStack(alignment: .leading, spacing: D.Spacing.small) {
            SectionHeader(title: "Free practice", trailing: enabled ? nil : "More after 4 kana")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: sizeClass == .regular ? 240 : 150), spacing: D.Spacing.medium)], spacing: D.Spacing.medium) {
                practiceTile(.recognize, title: "Read", icon: "eye.fill", tint: D.Illustration.lavender, enabled: enabled)
                practiceTile(.listen, title: "Listen", icon: "ear.fill", tint: D.Illustration.mint, enabled: enabled)
                practiceTile(.write, title: "Write", icon: "pencil.tip", tint: D.Illustration.sakura, enabled: true)
                practiceTile(.lookAlikes, title: "Look-alikes", icon: "square.on.square", tint: D.Illustration.softButter,
                             enabled: !QuizBuilder.confusableSet(in: pool).isEmpty)
            }
        }
    }

    private func practiceTile(_ mode: PracticeMode, title: LocalizedStringKey, icon: String, tint: Color, enabled: Bool) -> some View {
        Button { startPractice(mode) } label: {
            HStack(spacing: D.Spacing.medium) {
                Image(systemName: icon).font(.headline).foregroundStyle(D.Colors.label)
                    .frame(width: 40, height: 40).background(tint, in: RoundedRectangle(cornerRadius: D.Radius.tile, style: .continuous))
                Text(title).font(D.Typography.headline).foregroundStyle(D.Colors.label)
                Spacer(minLength: 0)
            }
            .surfaceCard(padding: D.Spacing.medium)
            .opacity(enabled ? 1 : 0.5)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private func startPractice(_ mode: PracticeMode) {
        var rng = SystemRandomNumberGenerator()
        let pool = learnedPool
        let plan = mode == .write && pool.count < 4
            ? SessionPlanner.firstTraces(script: preferred)
            : SessionPlanner.practice(mode: mode, pool: pool, using: &rng)
        guard !plan.isEmpty else { return }
        launch = SessionLaunch(plan: plan)
    }

    // MARK: Path

    private var path: some View {
        let units = KanaCatalog.units(for: preferred)
        let currentIndex = units.firstIndex { unit in unit.kana.contains { !store.isLearned($0) } } ?? units.count
        let window = units.indices.filter { $0 >= currentIndex - 1 && $0 <= currentIndex + 3 }
        return VStack(alignment: .leading, spacing: D.Spacing.small) {
            SectionHeader(title: "Your path", trailing: "\(store.learnedCount(in: KanaCatalog.characters(for: preferred)))/\(KanaCatalog.characters(for: preferred).count)")
            VStack(alignment: .leading, spacing: 0) {
                ForEach(window, id: \.self) { index in
                    let unit = units[index]
                    let learned = store.learnedCount(in: unit.kana)
                    PathStop(title: unit.title, preview: unit.preview,
                             state: index < currentIndex ? .done : index == currentIndex ? .current : .locked,
                             progress: Double(learned) / Double(unit.kana.count))
                    if index != window.last || currentIndex + 3 >= units.count - 1 {
                        Rectangle().fill(D.Colors.separator).frame(width: 2, height: 16).padding(.leading, 21).accessibilityHidden(true)
                    }
                }
                if currentIndex + 3 >= units.count - 1 {
                    HStack(spacing: D.Spacing.medium) {
                        PathFlag().frame(width: 44, height: 40)
                        Text("\(preferred.title) complete").font(D.Typography.subheadline.weight(.semibold)).foregroundStyle(D.Colors.labelSecondary)
                    }
                }
            }
            .surfaceCard()
        }
    }
}

/// Seven dots for the last seven days. Rest days are simply empty, never red.
struct WeekStrip: View {
    let store: ProgressStore
    let today: Date

    var body: some View {
        let week = StudyDay.week(activeDays: store.activeDays, today: today)
        HStack(spacing: 0) {
            ForEach(week, id: \.date) { day in
                VStack(spacing: 6) {
                    Text(day.date, format: .dateTime.weekday(.narrow))
                        .font(D.Typography.footnote.weight(.semibold)).foregroundStyle(D.Colors.labelTertiary)
                    ZStack {
                        Circle().fill(day.active ? D.Colors.primary : D.Colors.fill).frame(width: 28, height: 28)
                        if day.active { Image(systemName: "checkmark").font(.caption.weight(.heavy)).foregroundStyle(D.Colors.onPrimary) }
                    }
                    .overlay(Circle().stroke(Calendar.current.isDate(day.date, inSameDayAs: today) ? D.Colors.primary : .clear, lineWidth: 2).padding(-3))
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(day.date, format: .dateTime.weekday(.wide)))
                .accessibilityValue(day.active ? Text("Practiced") : Text("No practice"))
            }
        }
        .surfaceCard(padding: D.Spacing.medium)
    }
}

extension View {
    /// Screens without a navigation bar: content scrolls away behind the clock and battery instead of under them.
    func statusBarBacking(_ color: Color) -> some View {
        safeAreaInset(edge: .top, spacing: 0) {
            Color.clear.frame(height: 0).background(color, ignoresSafeAreaEdges: .top)
        }
    }
}
