import SwiftUI

private typealias D = LingraphDesign

/// Numbered paths show starting points; the moving highlight shows writing direction.
struct StrokeOrderGuide: View {
    let strokes: [[CGPoint]]
    let rect: CGRect
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var started = Date.now

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: reduceMotion)) { context in
            Canvas { canvas, _ in
                let elapsed = max(0, context.date.timeIntervalSince(started))
                let cycle = Double(strokes.count) * 0.9 + 1.2
                let phase = elapsed.truncatingRemainder(dividingBy: cycle)
                for (index, points) in strokes.enumerated() {
                    guard let first = points.first else { continue }
                    func position(_ point: CGPoint) -> CGPoint {
                        CGPoint(x: rect.minX + point.x * rect.width, y: rect.minY + point.y * rect.height)
                    }
                    let path = Self.smooth(points.map(position))
                    canvas.stroke(path, with: .color(D.Colors.labelTertiary.opacity(0.32)), style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round))
                    let start = position(first)
                    let number = Text("\(index + 1)").font(.system(size: 11, weight: .bold)).foregroundStyle(D.Colors.primary)
                    canvas.draw(number, at: CGPoint(x: start.x - 14, y: start.y - 12))
                    if !reduceMotion, phase >= Double(index) * 0.9, phase < Double(index + 1) * 0.9 {
                        let progress = (phase - Double(index) * 0.9) / 0.9
                        canvas.stroke(path.trimmedPath(from: 0, to: progress), with: .color(D.Colors.primary.opacity(0.8)), style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round))
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// The references are sampled points. Curves flow through them (Catmull-Rom), but sharp turns stay sharp.
    static func smooth(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        func tangent(_ i: Int) -> CGVector {
            guard i > 0, i < points.count - 1 else { return .zero }
            let a = CGVector(dx: points[i].x - points[i - 1].x, dy: points[i].y - points[i - 1].y)
            let b = CGVector(dx: points[i + 1].x - points[i].x, dy: points[i + 1].y - points[i].y)
            let lengthA = hypot(a.dx, a.dy), lengthB = hypot(b.dx, b.dy)
            guard lengthA > 0, lengthB > 0, (a.dx * b.dx + a.dy * b.dy) / (lengthA * lengthB) > 0.1 else { return .zero }
            // Scaled by the shorter side so the curve never overshoots.
            let reach = min(lengthA, lengthB) / 3, x = a.dx / lengthA + b.dx / lengthB, y = a.dy / lengthA + b.dy / lengthB
            let length = max(hypot(x, y), 0.0001)
            return CGVector(dx: x / length * reach, dy: y / length * reach)
        }
        for i in points.indices.dropFirst() {
            let from = tangent(i - 1), to = tangent(i)
            path.addCurve(to: points[i],
                          control1: CGPoint(x: points[i - 1].x + from.dx, y: points[i - 1].y + from.dy),
                          control2: CGPoint(x: points[i].x - to.dx, y: points[i].y - to.dy))
        }
        return path
    }
}
