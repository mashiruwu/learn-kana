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
                    var path = Path()
                    path.move(to: position(first))
                    for point in points.dropFirst() { path.addLine(to: position(point)) }
                    canvas.stroke(path, with: .color(D.Colors.labelTertiary.opacity(0.32)), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                    let start = position(first)
                    let number = Text("\(index + 1)").font(.system(size: 11, weight: .bold)).foregroundStyle(D.Colors.primary)
                    canvas.draw(number, at: CGPoint(x: start.x - 9, y: start.y - 9))
                    if !reduceMotion, phase >= Double(index) * 0.9, phase < Double(index + 1) * 0.9 {
                        let progress = (phase - Double(index) * 0.9) / 0.9
                        canvas.stroke(path.trimmedPath(from: 0, to: progress), with: .color(D.Colors.primary.opacity(0.8)), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
