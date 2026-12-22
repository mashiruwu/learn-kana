import SwiftUI

private typealias D = LingraphDesign

/// Streak flame: lit after today's practice, a calm outline before. Never red, never a warning.
struct StreakFlame: View {
    var lit = true

    var body: some View {
        Canvas { context, size in
            let w = size.width, h = size.height
            var outer = Path()
            outer.move(to: CGPoint(x: w * 0.5, y: 0))
            outer.addCurve(to: CGPoint(x: w * 0.5, y: h), control1: CGPoint(x: w * 1.15, y: h * 0.45), control2: CGPoint(x: w * 1.05, y: h))
            outer.addCurve(to: CGPoint(x: w * 0.5, y: 0), control1: CGPoint(x: -w * 0.05, y: h), control2: CGPoint(x: -w * 0.15, y: h * 0.45))
            var inner = Path()
            inner.move(to: CGPoint(x: w * 0.5, y: h * 0.42))
            inner.addCurve(to: CGPoint(x: w * 0.5, y: h), control1: CGPoint(x: w * 0.85, y: h * 0.7), control2: CGPoint(x: w * 0.8, y: h))
            inner.addCurve(to: CGPoint(x: w * 0.5, y: h * 0.42), control1: CGPoint(x: w * 0.2, y: h), control2: CGPoint(x: w * 0.15, y: h * 0.7))
            if lit {
                context.fill(outer, with: .color(D.Colors.warning))
                context.fill(inner, with: .color(D.Illustration.butter))
            } else {
                context.stroke(outer, with: .color(D.Colors.labelTertiary), lineWidth: 1.8)
            }
        }
        .accessibilityHidden(true)
    }
}

/// The hero on Today: stacked back cards in the four tints, a big kana, and Nori.
struct TodayArtwork: View {
    let glyph: String
    var mood: NoriMascot.Mood = .greeting

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: D.Radius.largeTile, style: .continuous).fill(D.Illustration.mint)
                .frame(width: 92, height: 110).rotationEffect(.degrees(-12)).offset(x: -34, y: 6)
            RoundedRectangle(cornerRadius: D.Radius.largeTile, style: .continuous).fill(D.Illustration.sakura)
                .frame(width: 92, height: 110).rotationEffect(.degrees(10)).offset(x: 30, y: 2)
            RoundedRectangle(cornerRadius: D.Radius.largeTile, style: .continuous).fill(D.Colors.surface)
                .frame(width: 96, height: 116)
                .overlay(Text(verbatim: glyph).font(.system(size: 60, weight: .medium, design: .rounded)).foregroundStyle(D.Colors.label))
                .lingraphElevation()
            NoriMascot(mood: mood, animated: false).frame(width: 74, height: 74).offset(x: 62, y: 44)
        }
        .frame(width: 180, height: 150)
        .accessibilityHidden(true)
    }
}

/// One stop on the learning path.
struct PathStop: View {
    enum State { case done, current, locked }
    let title: String
    let preview: String
    let state: State
    let progress: Double

    var body: some View {
        HStack(spacing: D.Spacing.medium) {
            ZStack {
                Circle().fill(fill).frame(width: 44, height: 44)
                switch state {
                case .done: Image(systemName: "checkmark").font(.headline.weight(.heavy)).foregroundStyle(D.Colors.onPrimary)
                case .current: StrengthRing(strength: progress, lineWidth: 4).frame(width: 34, height: 34)
                case .locked: Circle().fill(D.Colors.fillStrong).frame(width: 10, height: 10)
                }
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(D.Typography.headline).foregroundStyle(state == .locked ? D.Colors.labelSecondary : D.Colors.label)
                Text(verbatim: preview).font(D.Typography.subheadline).foregroundStyle(D.Colors.labelSecondary)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(stateLabel)
    }

    private var fill: Color {
        switch state {
        case .done: D.Colors.success
        case .current: D.Colors.selectedFill
        case .locked: D.Colors.fill
        }
    }

    private var stateLabel: Text {
        switch state {
        case .done: Text("Learned")
        case .current: Text("In progress")
        case .locked: Text("Coming up")
        }
    }
}

/// End of the path: a small flag.
struct PathFlag: View {
    var body: some View {
        Canvas { context, size in
            let pole = Path(roundedRect: CGRect(x: size.width * 0.3, y: 2, width: 3, height: size.height - 4), cornerRadius: 1.5)
            context.fill(pole, with: .color(D.Colors.labelSecondary))
            var flag = Path()
            flag.move(to: CGPoint(x: size.width * 0.3 + 3, y: 4))
            flag.addLine(to: CGPoint(x: size.width * 0.9, y: size.height * 0.22))
            flag.addLine(to: CGPoint(x: size.width * 0.3 + 3, y: size.height * 0.42))
            flag.closeSubpath()
            context.fill(flag, with: .color(D.Colors.warning))
        }
        .accessibilityHidden(true)
    }
}

/// Completion: Nori celebrating among soft sparkles.
struct CompletionArtwork: View {
    var good = true

    var body: some View {
        ZStack {
            Circle().fill(good ? D.Illustration.butter : D.Illustration.lavender).frame(width: 170, height: 170)
            ForEach(Array(sparkles.enumerated()), id: \.offset) { _, s in
                Image(systemName: "sparkle").font(.system(size: s.2, weight: .bold))
                    .foregroundStyle(good ? D.Colors.warning : D.Colors.primary)
                    .offset(x: s.0, y: s.1)
            }
            NoriMascot(mood: good ? .celebrating : .greeting).frame(width: 150, height: 150)
        }
        .frame(width: 220, height: 200)
        .accessibilityHidden(true)
    }

    private var sparkles: [(CGFloat, CGFloat, CGFloat)] { [(-92, -60, 18), (96, -46, 14), (-80, 64, 12), (88, 70, 20)] }
}
