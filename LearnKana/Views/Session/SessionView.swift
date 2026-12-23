import SwiftUI

private typealias D = LingraphDesign

/// Full-screen session: top bar with progress, one step at a time, completion at the end.
struct SessionView: View {
    @State var model: SessionModel
    let onKeepGoing: (() -> Void)?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(Settings.autoplayAudio) private var autoplayAudio = true

    var body: some View {
        ZStack {
            D.Colors.background.ignoresSafeArea()
            if model.isFinished {
                CompletionView(model: model, onDone: close, onKeepGoing: onKeepGoing.map { action in { close(); action() } })
                    .transition(.opacity)
            } else if let step = model.current {
                VStack(spacing: D.Spacing.large) {
                    topBar.dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    content(for: step)
                        .id("\(model.index)-\(step.id)")
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
                }
                .padding(.horizontal, D.Spacing.screenHorizontal)
                .padding(.bottom, D.Spacing.medium)
                .readableColumn()
            }
        }
        .animation(D.Motion.standard(reduceMotion), value: model.index)
        .onChange(of: model.index, initial: true) { autoplay() }
    }

    private var topBar: some View {
        HStack(spacing: D.Spacing.medium) {
            IconButton(systemImage: "xmark", label: "Close session") { model.leave(); close() }
            ProgressBar(value: model.progress, height: 10)
                .animation(D.Motion.standard(reduceMotion), value: model.progress)
            Text(verbatim: "\(min(model.index + 1, model.steps.count))/\(model.steps.count)")
                .font(D.Typography.footnote.weight(.bold)).monospacedDigit()
                .foregroundStyle(D.Colors.labelSecondary)
                .accessibilityLabel(Text("Step \(min(model.index + 1, model.steps.count)) of \(model.steps.count)"))
        }
        .padding(.top, D.Spacing.small)
    }

    @ViewBuilder private func content(for step: SessionStep) -> some View {
        switch step {
        case .intro(let kana):
            IntroStepView(kana: kana, onContinue: model.finishIntro)
        case .recognize(let kana, let options):
            ChoiceStepView(model: model, prompt: .glyph(kana), options: options.map { ($0, $0) })
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        case .listen(let kana, let options):
            ChoiceStepView(model: model, prompt: .sound(kana), options: options.map { ($0.kana, $0.kana) })
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        case .write(let kana, let trace):
            WriteStepView(kana: kana, trace: trace,
                          onResult: { correct, hint in model.writingResult(correct: correct, usedHint: hint) },
                          onSkip: model.skip, onContinue: model.next)
                // The canvas needs the room: past this size it would be too small to write in.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
    }

    private func autoplay() {
        guard let step = model.current else { return }
        switch step {
        case .listen(let kana, _): Speech.shared.speak(kana)
        case .intro(let kana) where autoplayAudio: Speech.shared.speak(kana)
        default: break
        }
    }

    private func close() { dismiss() }
}

// MARK: Intro

struct IntroStepView: View {
    let kana: KanaCharacter
    let onContinue: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: D.Spacing.large) {
                Text("A new kana").font(D.Typography.sectionCaption).textCase(.uppercase).foregroundStyle(D.Colors.primary)
                KanaHeroCard(kana: kana)
                KanaFactsCard(kana: kana)
            }
            .padding(.vertical, D.Spacing.small)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            Button("Got it", action: onContinue).buttonStyle(PrimaryButtonStyle()).padding(.top, D.Spacing.small)
                .background(D.Colors.background)
        }
    }
}

/// Big glyph on its tint with a play button. Shared by intro and detail.
struct KanaHeroCard: View {
    let kana: KanaCharacter

    var body: some View {
        VStack(spacing: D.Spacing.small) {
            Text(verbatim: kana.kana)
                .font(.system(size: kana.kana.count > 1 ? 96 : 120, weight: .medium, design: .rounded))
                .foregroundStyle(D.Colors.label)
                .minimumScaleFactor(0.5)
                .accessibilityLabel(Text(verbatim: kana.kana))
            Text(verbatim: kana.romaji).font(D.Typography.screenTitle).foregroundStyle(D.Colors.labelSecondary)
                .accessibilityLabel(Text("Pronounced \(kana.romaji)"))
            Button { Speech.shared.speak(kana) } label: {
                Label("Play sound", systemImage: "speaker.wave.2.fill")
            }
            .buttonStyle(PlainActionStyle())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, D.Spacing.xLarge)
        .background {
            ZStack {
                D.Illustration.tint(for: kana.id, large: true)
                SeigaihaPattern()
            }
            .clipShape(RoundedRectangle(cornerRadius: D.Radius.card, style: .continuous))
        }
    }
}

/// Mnemonic, example word, strokes and counterpart.
struct KanaFactsCard: View {
    let kana: KanaCharacter

    var body: some View {
        VStack(alignment: .leading, spacing: D.Spacing.medium) {
            if let mnemonic = KanaContent.shared.mnemonic(for: kana) {
                fact(icon: "lightbulb.fill", title: "Remember it", text: mnemonic)
            }
            if let example = KanaContent.shared.example(for: kana) {
                HStack(alignment: .top, spacing: D.Spacing.medium) {
                    icon("text.book.closed.fill")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Example").font(D.Typography.sectionCaption).textCase(.uppercase).foregroundStyle(D.Colors.labelSecondary)
                        HStack(spacing: D.Spacing.small) {
                            Text(verbatim: example.word).font(.title3.weight(.bold)).foregroundStyle(D.Colors.label)
                            Button { Speech.shared.speak(text: example.word) } label: { Image(systemName: "speaker.wave.2") }
                                .buttonStyle(.plain).foregroundStyle(D.Colors.primary)
                                .frame(minWidth: 32, minHeight: 32)
                                .accessibilityLabel(Text("Play example word"))
                        }
                        Text(verbatim: "\(example.romaji) · \(example.meaning)").font(D.Typography.subheadline).foregroundStyle(D.Colors.labelSecondary)
                    }
                }
            }
            HStack(spacing: D.Spacing.small) {
                if let strokes = kana.strokes { Pill(text: String(localized: "\(strokes) strokes"), systemImage: "pencil.tip") }
                if let other = KanaCatalog.counterpart(of: kana) {
                    Pill(text: "\(other.script.title) \(other.kana)", tint: D.Colors.labelSecondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .surfaceCard()
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name).font(.subheadline.weight(.bold)).foregroundStyle(D.Colors.primary)
            .frame(width: 32, height: 32).background(D.Colors.iconTint, in: Circle()).accessibilityHidden(true)
    }

    private func fact(icon name: String, title: LocalizedStringKey, text: String) -> some View {
        HStack(alignment: .top, spacing: D.Spacing.medium) {
            icon(name)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(D.Typography.sectionCaption).textCase(.uppercase).foregroundStyle(D.Colors.labelSecondary)
                Text(text).font(D.Typography.body).foregroundStyle(D.Colors.label).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: Multiple choice

struct ChoiceStepView: View {
    enum Prompt { case glyph(KanaCharacter), sound(KanaCharacter) }

    let model: SessionModel
    let prompt: Prompt
    /// (value, label) pairs.
    let options: [(String, String)]
    @Environment(\.dynamicTypeSize) private var typeSize

    private var kana: KanaCharacter {
        switch prompt { case .glyph(let k), .sound(let k): k }
    }

    var body: some View {
        VStack(spacing: D.Spacing.large) {
            promptView
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: D.Spacing.medium), count: 2),
                      spacing: D.Spacing.medium) {
                ForEach(Array(options.enumerated()), id: \.element.0) { index, option in
                    optionButton(value: option.0, label: option.1).entrance(index)
                }
            }
            // Room for the answer is always reserved, so the options never jump under the finger.
            VStack(spacing: 0) { feedbackBar }.frame(maxWidth: .infinity, minHeight: 100, alignment: .top)
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder private var promptView: some View {
        VStack(spacing: D.Spacing.small) {
            switch prompt {
            case .glyph(let kana):
                Text("How do you read this?").font(D.Typography.sectionCaption).textCase(.uppercase).foregroundStyle(D.Colors.labelSecondary)
                Text(verbatim: kana.kana)
                    .font(.system(size: 144, weight: .medium, design: .rounded))
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(D.Colors.label)
                    .padding(.bottom, D.Spacing.section)
                    .frame(maxWidth: .infinity, minHeight: 160, maxHeight: 420)
                    .background { promptBackground }
                    .reaction(trigger: model.reactionCount, correct: model.feedback == .correct)
            case .sound(let kana):
                Text("Which kana do you hear?").font(D.Typography.sectionCaption).textCase(.uppercase).foregroundStyle(D.Colors.labelSecondary)
                Button { Speech.shared.speak(kana) } label: {
                    VStack(spacing: D.Spacing.small) {
                        Image(systemName: "speaker.wave.3.fill").font(.system(size: 54, weight: .bold))
                        Text("Play again").font(D.Typography.headline)
                    }
                    .foregroundStyle(D.Colors.primary)
                    .padding(.bottom, D.Spacing.section)
                    .frame(maxWidth: .infinity, minHeight: 160, maxHeight: 420)
                    .background { promptBackground }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Play the sound again"))
                .reaction(trigger: model.reactionCount, correct: model.feedback == .correct)
                if !Speech.shared.isAvailable {
                    Text("No Japanese voice is installed. Add one in Settings › Accessibility › Spoken Content.")
                        .font(D.Typography.footnote).foregroundStyle(D.Colors.warning).multilineTextAlignment(.center)
                }
            }
        }
    }

    /// Waves on the kana's tint, with Nori keeping company and cheering a right answer.
    private var promptBackground: some View {
        ZStack(alignment: .bottomTrailing) {
            D.Illustration.tint(for: kana.id, large: true)
            SeigaihaPattern()
            if !typeSize.isAccessibilitySize {
                NoriMascot(mood: model.feedback == .correct ? .celebrating : model.isAnswered ? .greeting : .thinking)
                    .frame(width: 96, height: 96)
                    .padding(D.Spacing.small)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: D.Radius.card, style: .continuous))
    }

    private func optionButton(value: String, label: String) -> some View {
        let state = optionState(value)
        return Button { model.choose(value) } label: {
            Text(verbatim: label)
                .font(.system(size: label.count <= 2 && label.unicodeScalars.first.map { $0.value > 0x3000 } == true ? 40 : 26,
                              weight: .bold, design: .rounded))
                .foregroundStyle(D.Colors.label)
                .frame(maxWidth: .infinity, minHeight: 72)
                .background(state.fill, in: RoundedRectangle(cornerRadius: D.Radius.tile, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: D.Radius.tile, style: .continuous).stroke(state.stroke, lineWidth: state.width))
        }
        .buttonStyle(.plain)
        .disabled(model.isAnswered)
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityAddTraits(model.selectedOption == value ? .isSelected : [])
    }

    /// Neutral until answered, so nothing looks preselected.
    private func optionState(_ value: String) -> (fill: Color, stroke: Color, width: CGFloat) {
        guard model.isAnswered else { return (D.Colors.surface, D.Colors.separator, D.Border.regular) }
        let expected: String = if case .wrong(let e) = model.feedback { e } else { model.selectedOption ?? "" }
        if value == expected { return (D.Colors.successFill, D.Colors.success, D.Border.selected) }
        if value == model.selectedOption { return (D.Colors.warningFill, D.Colors.warning, D.Border.selected) }
        return (D.Colors.surface, D.Colors.separator, D.Border.regular)
    }

    @ViewBuilder private var feedbackBar: some View {
        if model.isAnswered {
            VStack(spacing: D.Spacing.medium) {
                HStack(spacing: D.Spacing.small) {
                    switch model.feedback {
                    case .correct:
                        Label("Correct!", systemImage: "checkmark.circle.fill").foregroundStyle(D.Colors.success)
                    case .wrong:
                        Label("It's \(kana.kana) · \(kana.romaji). It will come back soon.", systemImage: "arrow.uturn.backward.circle.fill")
                            .foregroundStyle(D.Colors.warning)
                    case .none:
                        EmptyView()
                    }
                    Spacer(minLength: 0)
                }
                .font(D.Typography.headline)
                .accessibilityElement(children: .combine)
                Button("Continue", action: model.next).buttonStyle(PrimaryButtonStyle())
            }
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}

// MARK: Completion

struct CompletionView: View {
    let model: SessionModel
    let onDone: () -> Void
    let onKeepGoing: (() -> Void)?
    private let store = ProgressStore.shared

    var body: some View {
        ScrollView {
            VStack(spacing: D.Spacing.xLarge) {
                CompletionArtwork(good: model.accuracy >= 70).padding(.top, D.Spacing.section)
                VStack(spacing: D.Spacing.small) {
                    Text(title).font(D.Typography.largeTitle).foregroundStyle(D.Colors.label)
                    Text(subtitle).font(D.Typography.body).foregroundStyle(D.Colors.labelSecondary)
                }
                .multilineTextAlignment(.center)
                HStack(spacing: D.Spacing.medium) {
                    stat(value: model.accuracy, suffix: "%", label: "Accuracy")
                    stat(value: model.learnedKana.count, label: "New kana")
                    stat(value: store.streak(today: .now), label: "Day streak")
                }
                if !model.learnedKana.isEmpty {
                    Text(verbatim: model.learnedKana.map(\.kana).joined(separator: "  "))
                        .font(.title.weight(.bold)).foregroundStyle(D.Colors.primary)
                        .accessibilityLabel(Text("Learned: \(model.learnedKana.map(\.kana).joined(separator: ", "))"))
                }
            }
            .padding(.horizontal, D.Spacing.screenHorizontal)
            .readableColumn()
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: D.Spacing.small) {
                Button("Done", action: onDone).buttonStyle(PrimaryButtonStyle())
                if let onKeepGoing { Button("Practice a bit more", action: onKeepGoing).buttonStyle(PlainActionStyle()) }
            }
            .padding(.horizontal, D.Spacing.screenHorizontal)
            .padding(.bottom, D.Spacing.small)
            .readableColumn()
            .background(D.Colors.background)
        }
        .onAppear { Haptics.play(.success) }
    }

    private var title: String {
        model.accuracy >= 90 ? String(localized: "Beautiful work!") : model.accuracy >= 60 ? String(localized: "Nice session!") : String(localized: "Every try counts")
    }

    private var subtitle: String {
        // Free practice counts for the streak but leaves the review schedule alone.
        guard case .daily = model.kind else { return String(localized: "Practice as much as you like. It counts for your streak.") }
        return model.accuracy >= 60
            ? String(localized: "Your reviews are scheduled. See you tomorrow!")
            : String(localized: "The tricky ones will come back sooner, so they stick.")
    }

    private func stat(value: Int, suffix: String = "", label: LocalizedStringKey) -> some View {
        VStack(spacing: 2) {
            CountUpText(value: value, suffix: suffix).font(.title2.weight(.heavy)).foregroundStyle(D.Colors.label)
            Text(label).font(D.Typography.footnote).foregroundStyle(D.Colors.labelSecondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .surfaceCard(padding: D.Spacing.medium)
        .accessibilityElement(children: .combine)
    }
}
