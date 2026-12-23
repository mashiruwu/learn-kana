import CoreGraphics
import Foundation

/// Reads one handwritten kana by comparing its ink with the reference strokes of every kana.
/// General text recognition is built for lines of text and often returns nothing for a single
/// character, so this looks at the shape itself. It ignores size and position, and tolerates
/// joined or split strokes: stroke order is checked separately by `StrokeOrder`.
struct KanaShapeMatcher {
    struct Outcome: Equatable {
        let isMatch: Bool
        /// The kana the drawing resembles most, for feedback when it isn't the one asked for.
        let closest: String?
    }

    /// Highest score (0 = identical) that still counts as the kana.
    static let easyLimit: CGFloat = 0.135
    static let normalLimit: CGFloat = 0.11
    /// Another kana has to look this much closer before the drawing is refused.
    static let easyMargin: CGFloat = 0.012
    static let normalMargin: CGFloat = 0.004

    /// The small kana of a yōon is written at half size, so the same wobble weighs about twice as much.
    static let smallKanaSlack: CGFloat = 1.45
    /// Much more or much less ink than the kana needs is a scribble or an unfinished drawing.
    static let inkRange: ClosedRange<CGFloat> = 0.5...1.7

    /// A point of ink and the unit direction it was drawn in.
    private struct Sample { let x, y, dx, dy: CGFloat }

    /// One accepted way of writing a kana.
    private struct Form { let samples: [Sample]; let inkLength: CGFloat }

    private let glyphs: [(kana: String, forms: [Form])]
    private let byKana: [String: [Form]]

    /// Each set of `references` maps single kana to their strokes in one style. Small kana share a shape with the full-size ones, so they are left out.
    init(references: [[String: [[CGPoint]]]]) {
        let small = Set("ぁぃぅぇぉっゃゅょゎァィゥェォッャュョヮ".map(String.init))
        var all: [String: [Form]] = [:]
        for style in references {
            for (kana, strokes) in style {
                all[kana, default: []].append(Form(samples: Self.samples(strokes), inkLength: Self.relativeLength(strokes)))
            }
        }
        byKana = all
        glyphs = all.filter { !small.contains($0.key) }.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    func evaluate(_ strokes: [[CGPoint]], target: String, lenient: Bool = true) -> Outcome {
        let ink = strokes.filter { !$0.isEmpty }
        let limit = lenient ? Self.easyLimit : Self.normalLimit
        let margin = lenient ? Self.easyMargin : Self.normalMargin
        let parts = target.map(String.init)
        guard !ink.isEmpty, parts.allSatisfy({ byKana[$0] != nil }) else { return Outcome(isMatch: false, closest: nil) }
        guard parts.count > 1 else { return single(ink, target: target, limit: limit, margin: margin) }

        // Yōon: try every place where the first kana could end and the small one begin.
        guard parts.count == 2, ink.count >= 2 else { return Outcome(isMatch: false, closest: nil) }
        var closest: String?
        var best = CGFloat.greatestFiniteMagnitude
        for split in 1..<ink.count {
            let halves = (Array(ink[..<split]), Array(ink[split...]))
            let a = single(halves.0, target: parts[0], limit: limit, margin: margin)
            let b = single(halves.1, target: parts[1], limit: limit * Self.smallKanaSlack, margin: margin * 2, among: Self.smallSets.first { $0.contains(parts[1]) })
            if a.isMatch, b.isMatch { return Outcome(isMatch: true, closest: target) }
            let score = Self.nearest(Self.samples(halves.0), byKana[parts[0]]!) + Self.nearest(Self.samples(halves.1), byKana[parts[1]]!)
            if score < best { best = score; closest = (a.closest ?? "") + (b.closest ?? "") }
        }
        return Outcome(isMatch: false, closest: closest)
    }

    private static let smallSets: [Set<String>] = [["ゃ", "ゅ", "ょ"], ["ャ", "ュ", "ョ"]]

    private func single(_ strokes: [[CGPoint]], target: String, limit: CGFloat, margin: CGFloat, among options: Set<String>? = nil) -> Outcome {
        let ink = Self.samples(strokes)
        let inkLength = Self.relativeLength(strokes)
        guard let forms = byKana[target], forms.contains(where: { Self.inkRange.contains(inkLength / $0.inkLength) }) else {
            return Outcome(isMatch: false, closest: nil)
        }
        let score = Self.nearest(ink, forms)
        var closest = target
        var best = score
        let rivals = options.map { set in set.compactMap { kana in byKana[kana].map { (kana: kana, forms: $0) } } } ?? glyphs
        for rival in rivals where rival.kana != target {
            let other = Self.nearest(ink, rival.forms)
            if other < best { best = other; closest = rival.kana }
        }
        return Outcome(isMatch: score <= limit && score <= best + margin, closest: closest)
    }

    // MARK: Shape

    /// Evenly spaced points along all strokes, centred and scaled to a unit box, each with its direction.
    private static func samples(_ strokes: [[CGPoint]], count: Int = 56) -> [Sample] {
        let points = strokes.flatMap { $0 }
        guard let minX = points.map(\.x).min(), let maxX = points.map(\.x).max(),
              let minY = points.map(\.y).min(), let maxY = points.map(\.y).max() else { return [] }
        let scale = max(maxX - minX, maxY - minY, 0.0001)
        let midX = (minX + maxX) / 2, midY = (minY + maxY) / 2
        let unit = strokes.map { $0.map { CGPoint(x: ($0.x - midX) / scale, y: ($0.y - midY) / scale) } }
        let total = unit.reduce(0) { $0 + length($1) }
        let step = max(total / CGFloat(count), 0.001)
        return unit.flatMap { stroke -> [Sample] in
            let n = max(2, Int((length(stroke) / step).rounded()) + 1)
            let line = resample(stroke, n)
            return line.indices.map { i in
                let a = line[max(0, i - 1)], b = line[min(line.count - 1, i + 1)]
                let reach = max(hypot(b.x - a.x, b.y - a.y), 0.0001)
                return Sample(x: line[i].x, y: line[i].y, dx: (b.x - a.x) / reach, dy: (b.y - a.y) / reach)
            }
        }
    }

    /// Ink length measured in sizes of the drawing itself.
    private static func relativeLength(_ strokes: [[CGPoint]]) -> CGFloat {
        let points = strokes.flatMap { $0 }
        guard let minX = points.map(\.x).min(), let maxX = points.map(\.x).max(),
              let minY = points.map(\.y).min(), let maxY = points.map(\.y).max() else { return 0 }
        return strokes.reduce(0) { $0 + length($1) } / max(maxX - minX, maxY - minY, 0.0001)
    }

    private static func length(_ line: [CGPoint]) -> CGFloat {
        zip(line, line.dropFirst()).reduce(0) { $0 + hypot($1.1.x - $1.0.x, $1.1.y - $1.0.y) }
    }

    private static func resample(_ line: [CGPoint], _ n: Int) -> [CGPoint] {
        let total = length(line)
        guard total > 0, line.count > 1 else { return Array(repeating: line[0], count: n) }
        var out: [CGPoint] = []
        var index = 0
        var walked: CGFloat = 0
        for i in 0..<n {
            let goal = total * CGFloat(i) / CGFloat(n - 1)
            while index < line.count - 2 {
                let d = hypot(line[index + 1].x - line[index].x, line[index + 1].y - line[index].y)
                if walked + d >= goal { break }
                walked += d
                index += 1
            }
            let a = line[index], b = line[index + 1]
            let d = hypot(b.x - a.x, b.y - a.y)
            let t = d == 0 ? 0 : min(1, max(0, (goal - walked) / d))
            out.append(CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
        }
        return out
    }

    /// How far each point is from the other drawing's nearest point, both ways. The worst tenth counts
    /// extra, so a missing or added mark (は, ば, ぱ) isn't averaged away.
    private static func distance(_ a: [Sample], _ b: [Sample]) -> CGFloat {
        guard !a.isEmpty, !b.isEmpty else { return .greatestFiniteMagnitude }
        var there = [CGFloat](repeating: .greatestFiniteMagnitude, count: a.count)
        var back = [CGFloat](repeating: .greatestFiniteMagnitude, count: b.count)
        // The gap between two points is the same both ways, so one pass fills both lists.
        a.withUnsafeBufferPointer { a in b.withUnsafeBufferPointer { b in
            there.withUnsafeMutableBufferPointer { there in back.withUnsafeMutableBufferPointer { back in
                var i = 0
                while i < a.count {
                    let p = a[i]
                    var best = CGFloat.greatestFiniteMagnitude
                    var j = 0
                    while j < b.count {
                        let q = b[j]
                        let dx = p.x - q.x, dy = p.y - q.y
                        // Direction matters, but which way the stroke was drawn doesn't.
                        let turn = (p.dx * q.dy - p.dy * q.dx) * 0.14
                        let d = dx * dx + dy * dy + turn * turn
                        if d < best { best = d }
                        if d < back[j] { back[j] = d }
                        j += 1
                    }
                    there[i] = best
                    i += 1
                }
            } }
        } }
        let one = summary(there), other = summary(back)
        return max(one, other) * 0.6 + (one + other) * 0.2
    }

    /// Distance to the closest of a kana's forms.
    private static func nearest(_ ink: [Sample], _ forms: [Form]) -> CGFloat {
        forms.map { distance(ink, $0.samples) }.min() ?? .greatestFiniteMagnitude
    }

    private static func summary(_ squares: [CGFloat]) -> CGFloat {
        let nearest = squares.map { $0.squareRoot() }.sorted(by: >)
        let mean = nearest.reduce(0, +) / CGFloat(nearest.count)
        let tail = nearest.prefix(max(1, nearest.count / 10))
        return mean * 0.7 + tail.reduce(0, +) / CGFloat(tail.count) * 0.3
    }
}
