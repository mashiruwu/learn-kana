import SwiftUI

private typealias D = LingraphDesign

// MARK: Buttons

struct PrimaryButtonStyle: ButtonStyle {
    var tint: Color = D.Colors.primary
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(D.Typography.headline)
            .foregroundStyle(D.Colors.onPrimary)
            .frame(maxWidth: .infinity, minHeight: D.Spacing.primaryControlHeight)
            .padding(.horizontal, D.Spacing.large)
            .background(tint.opacity(isEnabled ? 1 : 0.4), in: RoundedRectangle(cornerRadius: D.Radius.largeTile, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .contentShape(Rectangle())
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(D.Typography.headline)
            .foregroundStyle(D.Colors.primary.opacity(isEnabled ? 1 : 0.4))
            .frame(maxWidth: .infinity, minHeight: D.Spacing.primaryControlHeight)
            .padding(.horizontal, D.Spacing.large)
            .background(D.Colors.selectedFill, in: RoundedRectangle(cornerRadius: D.Radius.largeTile, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .contentShape(Rectangle())
    }
}

struct PlainActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(D.Typography.headline)
            .foregroundStyle(D.Colors.primary)
            .frame(minHeight: D.Spacing.minimumTapTarget)
            .padding(.horizontal, D.Spacing.medium)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(Rectangle())
    }
}

/// Round icon button for toolbars (close, speaker, clear).
struct IconButton: View {
    let systemImage: String
    let label: LocalizedStringKey
    var prominent = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.body.weight(.bold))
                .foregroundStyle(prominent ? D.Colors.onPrimary : D.Colors.label)
                .frame(width: D.Spacing.minimumTapTarget, height: D.Spacing.minimumTapTarget)
                .background(prominent ? D.Colors.primary : D.Colors.fill, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: Text blocks

struct SectionHeader: View {
    let title: LocalizedStringKey
    var trailing: LocalizedStringKey?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(D.Typography.sectionCaption)
                .textCase(.uppercase)
                .foregroundStyle(D.Colors.labelSecondary)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let trailing {
                Text(trailing).font(D.Typography.footnote).foregroundStyle(D.Colors.labelTertiary)
            }
        }
        .padding(.horizontal, D.Spacing.xSmall)
    }
}

struct Pill: View {
    let text: String
    var systemImage: String?
    var tint: Color = D.Colors.primary

    var body: some View {
        HStack(spacing: D.Spacing.xSmall) {
            if let systemImage { Image(systemName: systemImage).imageScale(.small) }
            Text(text)
        }
        .font(D.Typography.footnote.weight(.bold))
        .foregroundStyle(tint)
        .padding(.horizontal, D.Spacing.medium)
        .padding(.vertical, 6)
        .background(tint.opacity(0.12), in: Capsule())
    }
}

/// Compact two-line card row: icon tile, title, one line of detail, trailing accessory.
struct CompactRow<Accessory: View>: View {
    let title: String
    let detail: String
    let glyph: String
    let tint: Color
    @ViewBuilder var accessory: () -> Accessory

    var body: some View {
        HStack(spacing: D.Spacing.medium) {
            Text(verbatim: glyph)
                .font(.title2.weight(.bold))
                .foregroundStyle(D.Colors.label)
                .frame(width: 48, height: 48)
                .background(tint, in: RoundedRectangle(cornerRadius: D.Radius.tile, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(D.Typography.headline).foregroundStyle(D.Colors.label)
                Text(detail).font(D.Typography.subheadline).foregroundStyle(D.Colors.labelSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            accessory()
        }
        .surfaceCard(padding: D.Spacing.medium)
        .accessibilityElement(children: .combine)
    }
}

// MARK: Progress

struct ProgressBar: View {
    let value: Double
    var tint: Color = D.Colors.primary
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(D.Colors.fill)
                Capsule().fill(tint).frame(width: max(height, geo.size.width * min(max(value, 0), 1)))
                    .opacity(value > 0 ? 1 : 0)
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

struct StrengthRing: View {
    let strength: Double
    var lineWidth: CGFloat = 3

    var body: some View {
        ZStack {
            Circle().stroke(D.Colors.fill, lineWidth: lineWidth)
            Circle().trim(from: 0, to: strength)
                .stroke(strength >= Double(ReviewCard.masteredBox) / Double(ReviewCard.maxBox) ? D.Colors.success : D.Colors.primary,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .accessibilityHidden(true)
    }
}

/// Supportive streak badge: shows days, never a warning.
struct StreakPill: View {
    let days: Int
    let practicedToday: Bool

    var body: some View {
        HStack(spacing: 6) {
            StreakFlame(lit: practicedToday).frame(width: 18, height: 22)
            Text(days, format: .number).font(D.Typography.headline).monospacedDigit()
        }
        .foregroundStyle(D.Colors.label)
        .padding(.horizontal, D.Spacing.medium)
        .frame(minHeight: 36)
        .background(D.Colors.surface, in: Capsule())
        .lingraphElevation()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(days) day streak"))
        .accessibilityValue(practicedToday ? Text("Practiced today") : Text("Not practiced yet today"))
    }
}

// MARK: States

/// Designed empty / error / loading states: artwork, one sentence, one action.
struct StateView: View {
    enum Kind { case empty, error, loading }

    let kind: Kind
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: D.Spacing.large) {
            NoriMascot(mood: kind == .empty ? .greeting : .thinking, animated: kind == .loading)
                .frame(width: 120, height: 120)
            VStack(spacing: D.Spacing.small) {
                Text(title).font(D.Typography.headline).foregroundStyle(D.Colors.label)
                Text(message).font(D.Typography.subheadline).foregroundStyle(D.Colors.labelSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
            if kind == .loading {
                ProgressView().accessibilityLabel(Text("Loading"))
            } else if let actionTitle, let action {
                Button(actionTitle, action: action).buttonStyle(SecondaryButtonStyle())
            }
        }
        .padding(D.Spacing.xLarge)
        .frame(maxWidth: .infinity)
    }
}

// MARK: Motion helpers

private struct EntranceModifier: ViewModifier {
    let index: Int
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .offset(y: shown || reduceMotion ? 0 : 8)
            .opacity(shown || reduceMotion ? 1 : 0.65)
            .onAppear {
                guard !shown else { return }
                withAnimation(D.Motion.standard(reduceMotion)?.delay(Double(min(index, 6)) * 0.03)) { shown = true }
            }
    }
}

/// Correct answers pulse, wrong ones shake. Purely visual: taps keep working throughout.
private struct ReactionModifier: ViewModifier {
    let trigger: Int
    let correct: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: 0.0, trigger: trigger) { view, k in
            view.scaleEffect(correct && !reduceMotion ? 1 + 0.035 * k : 1)
                .offset(x: !correct && !reduceMotion ? 5 * k : 0)
        } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(1, duration: 0.07)
                CubicKeyframe(-0.7, duration: 0.08)
                CubicKeyframe(0, duration: 0.09)
            }
        }
    }
}

extension View {
    func entrance(_ index: Int = 0) -> some View { modifier(EntranceModifier(index: index)) }
    func reaction(trigger: Int, correct: Bool) -> some View { modifier(ReactionModifier(trigger: trigger, correct: correct)) }
}

/// Counts a number up once when it appears.
struct CountUpText: View {
    let value: Int
    var suffix: String = ""
    @State private var shown = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(verbatim: "\(shown)\(suffix)")
            .contentTransition(.numericText(value: Double(shown)))
            .monospacedDigit()
            .onAppear {
                if reduceMotion { shown = value; return }
                withAnimation(.easeOut(duration: 0.75)) { shown = value }
            }
            .accessibilityLabel(Text(verbatim: "\(value)\(suffix)"))
    }
}
