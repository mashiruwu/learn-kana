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

/// Seigaiha, the traditional Japanese wave pattern, as a quiet background texture.
struct SeigaihaPattern: View {
    var radius: CGFloat = 26

    var body: some View {
        Canvas { context, size in
            let rowHeight = radius / 2
            for row in 0...Int(size.height / rowHeight) + 2 {
                let shift = row.isMultiple(of: 2) ? 0 : radius
                for column in -1...Int(size.width / (radius * 2)) + 1 {
                    let center = CGPoint(x: CGFloat(column) * radius * 2 + shift, y: CGFloat(row) * rowHeight + rowHeight)
                    // Each wave shows only above the two in front of it.
                    var wave = context
                    wave.clip(to: Path(CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: rowHeight)))
                    for ring in [1.0, 0.66] {
                        let r = radius * ring - 1
                        wave.stroke(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                                    with: .color(D.Colors.surface.opacity(0.6)), lineWidth: 1.5)
                    }
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// The hero on Today: Nori between today's kana, over soft waves.
struct TodayArtwork: View {
    let glyphs: [String]
    var mood: NoriMascot.Mood = .greeting

    private let tints = [D.Illustration.sakura, D.Illustration.butter, D.Illustration.mint]
    /// Position (fractions), size and tilt of each card.
    private let slots: [(x: CGFloat, y: CGFloat, size: CGFloat, tilt: Double)] = [(0.17, 0.5, 72, -9), (0.82, 0.38, 60, 8), (0.66, 0.76, 42, -6)]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                SeigaihaPattern()
                ForEach(Array(glyphs.prefix(3).enumerated()), id: \.offset) { index, glyph in
                    let slot = slots[index]
                    Text(verbatim: glyph)
                        .font(.system(size: slot.size * 0.56, weight: .bold, design: .rounded))
                        .minimumScaleFactor(0.5)
                        .foregroundStyle(D.Colors.label)
                        .frame(width: slot.size, height: slot.size)
                        .background(tints[index], in: RoundedRectangle(cornerRadius: slot.size * 0.26, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: slot.size * 0.26, style: .continuous).stroke(D.Colors.surface, lineWidth: 3))
                        .rotationEffect(.degrees(slot.tilt))
                        .position(x: geo.size.width * slot.x, y: geo.size.height * slot.y)
                }
                NoriMascot(mood: mood)
                    .frame(width: nori(in: geo.size), height: nori(in: geo.size))
                    .position(x: geo.size.width * 0.46, y: geo.size.height * 0.54)
            }
        }
        .background(D.Illustration.lavender)
        .clipped()
        .accessibilityHidden(true)
    }

    /// Tall scenes are limited by width, so Nori never covers the cards.
    private func nori(in size: CGSize) -> CGFloat { min(size.height * 0.95, size.width * 0.44) }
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
            if state == .current { NoriMascot(mood: .greeting, animated: false).frame(width: 48, height: 48) }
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
