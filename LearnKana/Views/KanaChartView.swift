import SwiftUI

private typealias D = LingraphDesign

struct KanaChartView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Binding var launch: SessionLaunch?
    @State private var script: KanaScript = .hiragana
    @State private var selected: KanaCharacter?
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage(Settings.showRomajiHints) private var showRomaji = true
    private let store = ProgressStore.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: D.Spacing.section) {
                    Picker("Script", selection: $script) {
                        ForEach(KanaScript.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    summary
                    ForEach(KanaKind.allCases) { kind in section(kind) }
                    legend
                }
                .padding(.horizontal, D.Spacing.screenHorizontal)
                .padding(.bottom, D.Spacing.section)
                .readableColumn()
            }
            .background(D.Colors.background)
            .navigationTitle("Kana")
            .navigationBarTitleDisplayMode(sizeClass == .regular ? .inline : .automatic)
            .sheet(item: $selected) { KanaDetailView(kana: $0, launch: $launch) }
        }
    }

    private var summary: some View {
        let all = KanaCatalog.characters(for: script)
        let learned = store.learnedCount(in: all)
        let mastered = store.masteredCount(in: all)
        return HStack(spacing: D.Spacing.medium) {
            if !typeSize.isAccessibilitySize {
                NoriMascot(mood: learned == all.count ? .celebrating : .greeting).frame(width: 72, height: 72)
            }
            VStack(alignment: .leading, spacing: D.Spacing.small) {
                Text("\(learned) of \(all.count) learned").font(D.Typography.headline).foregroundStyle(D.Colors.label)
                ProgressBar(value: Double(learned) / Double(all.count))
                Label("\(mastered) mastered", systemImage: "star.fill")
                    .font(D.Typography.footnote.weight(.semibold)).foregroundStyle(D.Colors.success)
            }
        }
        .surfaceCard()
        .accessibilityElement(children: .combine)
    }

    private func section(_ kind: KanaKind) -> some View {
        let list = KanaCatalog.characters(for: script, kind: kind)
        let columns = Array(repeating: GridItem(.flexible(), spacing: D.Spacing.small), count: kind == .combo ? 3 : 5)
        return VStack(alignment: .leading, spacing: D.Spacing.small) {
            SectionHeader(title: LocalizedStringKey(kind.title), trailing: "\(store.learnedCount(in: list))/\(list.count)")
            LazyVGrid(columns: columns, spacing: D.Spacing.small) {
                ForEach(list) { kana in
                    Button { selected = kana } label: { cell(kana) }.buttonStyle(.plain)
                }
            }
        }
    }

    private func cell(_ kana: KanaCharacter) -> some View {
        let card = store.card(for: kana)
        return VStack(spacing: 2) {
            Text(verbatim: kana.kana).font(.title2.weight(.semibold)).foregroundStyle(D.Colors.label)
                .minimumScaleFactor(0.6).lineLimit(1)
            if showRomaji {
                Text(verbatim: kana.romaji).font(D.Typography.footnote).foregroundStyle(D.Colors.labelSecondary).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 64)
        .padding(.vertical, D.Spacing.xSmall)
        .background(card == nil ? D.Colors.surface : (card!.isMastered ? D.Colors.successFill : D.Colors.selectedFill),
                    in: RoundedRectangle(cornerRadius: D.Radius.tile, style: .continuous))
        .overlay(alignment: .topTrailing) {
            if let card { StrengthRing(strength: card.strength, lineWidth: 2.5).frame(width: 12, height: 12).padding(6) }
        }
        .overlay(RoundedRectangle(cornerRadius: D.Radius.tile, style: .continuous).stroke(D.Colors.separator, lineWidth: card == nil ? D.Border.hairline : 0))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(kana.kana), \(kana.romaji)"))
        .accessibilityValue(card == nil ? Text("Not learned yet") : card!.isMastered ? Text("Mastered") : Text("Learning"))
        .accessibilityHint(Text("Opens details"))
    }

    private var legend: some View {
        HStack(spacing: D.Spacing.large) {
            legendItem(D.Colors.surface, "New")
            legendItem(D.Colors.selectedFill, "Learning")
            legendItem(D.Colors.successFill, "Mastered")
        }
        .font(D.Typography.footnote)
        .foregroundStyle(D.Colors.labelSecondary)
        .frame(maxWidth: .infinity)
    }

    private func legendItem(_ color: Color, _ label: LocalizedStringKey) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 4).fill(color).frame(width: 14, height: 14)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(D.Colors.separator, lineWidth: D.Border.hairline))
            Text(label)
        }
    }
}

struct KanaDetailView: View {
    let kana: KanaCharacter
    @Binding var launch: SessionLaunch?
    @Environment(\.dismiss) private var dismiss
    private let store = ProgressStore.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: D.Spacing.large) {
                    KanaHeroCard(kana: kana)
                    KanaFactsCard(kana: kana)
                    status
                }
                .padding(.horizontal, D.Spacing.screenHorizontal)
                .padding(.bottom, D.Spacing.large)
                .readableColumn()
            }
            .background(D.Colors.background)
            .safeAreaInset(edge: .bottom) {
                Button("Practice writing") {
                    let plan = SessionPlan(kind: .practice(.write),
                                           steps: [.write(kana, trace: true), .write(kana, trace: false)],
                                           newKana: [], reviewKana: [kana])
                    dismiss()
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(350))
                        launch = SessionLaunch(plan: plan)
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, D.Spacing.screenHorizontal)
                .padding(.bottom, D.Spacing.small)
                .readableColumn()
                .background(D.Colors.background)
            }
            .navigationTitle(Text(verbatim: "\(kana.kana) · \(kana.romaji)"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.large])
    }

    private var status: some View {
        HStack(spacing: D.Spacing.medium) {
            if let card = store.card(for: kana) {
                StrengthRing(strength: card.strength, lineWidth: 4).frame(width: 36, height: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(card.isMastered ? "Mastered" : "Learning").font(D.Typography.headline).foregroundStyle(D.Colors.label)
                    if card.isDue(at: AppClock.now) {
                        Text("Due for review now").font(D.Typography.subheadline).foregroundStyle(D.Colors.labelSecondary)
                    } else {
                        Text("Next review \(card.due, format: .relative(presentation: .named))")
                            .font(D.Typography.subheadline).foregroundStyle(D.Colors.labelSecondary)
                    }
                }
            } else {
                Image(systemName: "sparkles").font(.title3).foregroundStyle(D.Colors.primary).frame(width: 36, height: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Not learned yet").font(D.Typography.headline).foregroundStyle(D.Colors.label)
                    Text("It will appear on your path soon.").font(D.Typography.subheadline).foregroundStyle(D.Colors.labelSecondary)
                }
            }
            Spacer(minLength: 0)
        }
        .surfaceCard()
        .accessibilityElement(children: .combine)
    }
}
