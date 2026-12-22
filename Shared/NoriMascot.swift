import SwiftUI

/// Nori, Lingraph's companion: a rice ball with a seaweed band, drawn in code so it stays sharp in any size and theme.
struct NoriMascot: View {
    enum Mood { case greeting, thinking, celebrating }

    var mood: Mood = .greeting
    var animated = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let ink = Color(red: 0.09, green: 0.09, blue: 0.13)
    private static let cheek = Color(red: 1, green: 0.66, blue: 0.74)
    private static let confetti: [Color] = [
        Color(red: 1, green: 0.84, blue: 0.36), Color(red: 0.70, green: 0.93, blue: 0.80),
        Color(red: 1, green: 0.72, blue: 0.80), Color(red: 0.55, green: 0.62, blue: 1),
    ]

    var body: some View {
        let isStatic = reduceMotion || !animated
        TimelineView(.animation(minimumInterval: 1 / 30, paused: isStatic)) { timeline in
            Canvas { context, size in
                let time = isStatic ? 1.0 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 600)
                draw(in: &context, size: size, time: time, isStatic: isStatic)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    /// Drawn on a 220 × 220 board.
    private func draw(in context: inout GraphicsContext, size: CGSize, time: Double, isStatic: Bool) {
        let scale = min(size.width, size.height) / 220
        context.scaleBy(x: scale, y: scale)

        let hop = mood == .celebrating ? abs(sin(time * 4)) * 14 : (sin(time * 2.2) + 1) * 3
        let tilt = mood == .thinking ? 6 + sin(time * 1.4) * 2 : sin(time * 2.2) * 2

        let shadowWidth = 110 - hop * 1.6
        context.fill(Path(ellipseIn: CGRect(x: 110 - shadowWidth / 2, y: 200, width: shadowWidth, height: 10)),
                     with: .color(.black.opacity(0.12)))
        if mood == .celebrating { drawConfetti(in: context, time: time) }

        var body = context
        body.translateBy(x: 110, y: 198 - hop)
        body.rotate(by: .degrees(tilt))

        // Arms behind the body.
        drawArm(in: body, x: -60, degrees: leftArmAngle(time))
        drawArm(in: body, x: 60, degrees: rightArmAngle(time))

        let rice = Self.riceShape()
        body.fill(rice, with: .color(LingraphDesign.Illustration.rice))
        body.stroke(rice, with: .color(Self.ink.opacity(0.10)), lineWidth: 2)
        body.drawLayer { layer in
            layer.clip(to: rice)
            layer.fill(Path(roundedRect: CGRect(x: -36, y: -64, width: 72, height: 70), cornerRadius: 6),
                       with: .color(LingraphDesign.Illustration.nori))
            // A soft sesame-like highlight.
            layer.fill(Path(ellipseIn: CGRect(x: -48, y: -150, width: 22, height: 12)), with: .color(.white.opacity(0.6)))
        }
        drawFace(in: body, time: time, isStatic: isStatic)

        if mood == .thinking {
            for (index, dot) in [(38.0, -156.0, 5.0), (52.0, -168.0, 7.0), (70.0, -180.0, 9.0)].enumerated() {
                let pulse = isStatic ? 1 : 0.6 + 0.4 * sin(time * 3 - Double(index))
                body.fill(Path(ellipseIn: CGRect(x: dot.0 - dot.2, y: dot.1 - dot.2, width: dot.2 * 2, height: dot.2 * 2)),
                          with: .color(LingraphDesign.Colors.primary.opacity(pulse)))
            }
        }
    }

    /// A rounded triangle, the classic onigiri.
    static func riceShape() -> Path {
        let top = CGPoint(x: 0, y: -176)
        let left = CGPoint(x: -84, y: -4)
        let right = CGPoint(x: 84, y: -4)
        var path = Path()
        path.move(to: CGPoint(x: 0, y: -4))
        path.addArc(tangent1End: right, tangent2End: top, radius: 30)
        path.addArc(tangent1End: top, tangent2End: left, radius: 34)
        path.addArc(tangent1End: left, tangent2End: right, radius: 30)
        path.closeSubpath()
        return path
    }

    private func leftArmAngle(_ time: Double) -> Double {
        switch mood {
        case .greeting: 28
        case .thinking: 20
        case .celebrating: 140 + sin(time * 8) * 12
        }
    }

    private func rightArmAngle(_ time: Double) -> Double {
        switch mood {
        case .greeting: -135 + sin(time * 6) * 16
        case .thinking: -150
        case .celebrating: -140 - sin(time * 8) * 12
        }
    }

    private func drawArm(in context: GraphicsContext, x: Double, degrees: Double) {
        var arm = context
        arm.translateBy(x: x, y: -40)
        arm.rotate(by: .degrees(degrees))
        let shape = Path(roundedRect: CGRect(x: -8, y: -4, width: 16, height: 38), cornerRadius: 8)
        arm.fill(shape, with: .color(LingraphDesign.Illustration.rice))
        arm.stroke(shape, with: .color(Self.ink.opacity(0.10)), lineWidth: 2)
    }

    private func drawFace(in context: GraphicsContext, time: Double, isStatic: Bool) {
        let line = StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round)
        let blinks = !isStatic && time.truncatingRemainder(dividingBy: 3.8) < 0.14
        let look = mood == .thinking ? CGPoint(x: 3, y: -4) : .zero
        let eyeY = -104.0

        for x in [-22.0, 22.0] {
            if mood == .celebrating {
                var eye = Path()
                eye.move(to: CGPoint(x: x - 9, y: eyeY + 8))
                eye.addQuadCurve(to: CGPoint(x: x + 9, y: eyeY + 8), control: CGPoint(x: x, y: eyeY - 8))
                context.stroke(eye, with: .color(Self.ink), style: line)
            } else if blinks {
                var eye = Path()
                eye.move(to: CGPoint(x: x - 8, y: eyeY + 4))
                eye.addLine(to: CGPoint(x: x + 8, y: eyeY + 4))
                context.stroke(eye, with: .color(Self.ink), style: line)
            } else {
                context.fill(Path(ellipseIn: CGRect(x: x - 9, y: eyeY - 6, width: 18, height: 19)), with: .color(Self.ink))
                context.fill(Path(ellipseIn: CGRect(x: x - 1 + look.x, y: eyeY - 3 + look.y / 2, width: 6, height: 6)), with: .color(.white))
            }
            context.fill(Path(ellipseIn: CGRect(x: x * 1.7 - 8, y: eyeY + 16, width: 16, height: 10)), with: .color(Self.cheek))
        }

        var mouth = Path()
        let mouthY = eyeY + 22
        switch mood {
        case .greeting:
            mouth.move(to: CGPoint(x: -10, y: mouthY))
            mouth.addQuadCurve(to: CGPoint(x: 10, y: mouthY), control: CGPoint(x: 0, y: mouthY + 12))
            context.stroke(mouth, with: .color(Self.ink), style: line)
        case .thinking:
            mouth.move(to: CGPoint(x: -5, y: mouthY + 4))
            mouth.addQuadCurve(to: CGPoint(x: 9, y: mouthY), control: CGPoint(x: 4, y: mouthY + 6))
            context.stroke(mouth, with: .color(Self.ink), style: line)
        case .celebrating:
            mouth.move(to: CGPoint(x: -12, y: mouthY - 2))
            mouth.addLine(to: CGPoint(x: 12, y: mouthY - 2))
            mouth.addQuadCurve(to: CGPoint(x: -12, y: mouthY - 2), control: CGPoint(x: 0, y: mouthY + 24))
            context.fill(mouth, with: .color(Self.ink))
        }
    }

    private func drawConfetti(in context: GraphicsContext, time: Double) {
        for index in 0..<14 {
            let seed = Double(index)
            let fall = (time * 0.35 + seed * 0.137).truncatingRemainder(dividingBy: 1)
            var piece = context
            piece.opacity = min(1, (1 - fall) * 3)
            piece.translateBy(x: 12 + (seed * 61).truncatingRemainder(dividingBy: 196) + sin(time * 2 + seed) * 5, y: 4 + fall * 190)
            piece.rotate(by: .degrees(seed * 47 + time * 120))
            piece.fill(Path(roundedRect: CGRect(x: -4, y: -2.5, width: 8, height: 5), cornerRadius: 1.5),
                       with: .color(Self.confetti[index % Self.confetti.count]))
        }
    }
}

#Preview {
    HStack {
        NoriMascot(mood: .greeting)
        NoriMascot(mood: .thinking)
        NoriMascot(mood: .celebrating)
    }
    .padding()
}
