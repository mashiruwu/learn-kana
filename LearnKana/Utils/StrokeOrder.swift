import CoreGraphics
import Foundation
import PencilKit

/// Offline stroke references derived from KanjiVG, with its stroke order and direction.
struct StrokeOrder {
    /// The strokes the guide shows: they follow the letters as the app prints them.
    private static let data = load("kana-strokes")
    /// The same kana in brush handwriting, with its hooks and proportions. Also right, so checks accept it.
    private static let brush = load("kana-strokes-brush")

    private static func load(_ name: String) -> [String: [[CGPoint]]] {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let bytes = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([String: [[[Double]]]].self, from: bytes) else { return [:] }
        return decoded.mapValues { strokes in
            strokes.map { $0.filter { $0.count == 2 }.map { CGPoint(x: $0[0], y: $0[1]) } }
        }
    }

    /// Compares drawings with both forms.
    static let matcher = KanaShapeMatcher(references: [data, brush])

    static func points(of drawing: PKDrawing) -> [[CGPoint]] {
        drawing.strokes.map { stroke in stroke.path.map { $0.location.applying(stroke.transform) } }
    }

    static func reference(for kana: String) -> [[CGPoint]] { reference(for: kana, in: data) }

    static func brushReference(for kana: String) -> [[CGPoint]] { reference(for: kana, in: brush) }

    private static func reference(for kana: String, in data: [String: [[CGPoint]]]) -> [[CGPoint]] {
        let glyphs = Array(kana)
        return glyphs.enumerated().flatMap { index, glyph -> [[CGPoint]] in
            (data[String(glyph)] ?? []).map { stroke in
                stroke.map { p in
                    guard glyphs.count > 1 else { return p }
                    // Yōon is written left to right with a smaller second kana on the same baseline.
                    let scale: CGFloat = index == 0 ? 0.52 : 0.38
                    return CGPoint(x: p.x * scale + (index == 0 ? 0.04 : 0.55),
                                   y: p.y * scale + (index == 0 ? 0.24 : 0.38))
                }
            }
        }
    }

    /// Nil when the strokes follow either the printed or the brush form.
    static func issue(drawing: PKDrawing, kana: String) -> String? {
        let actual = points(of: drawing)
        guard let issue = issue(actual: actual, reference: reference(for: kana)) else { return nil }
        return self.issue(actual: actual, reference: brushReference(for: kana)) == nil ? nil : issue
    }

    /// Compare relative starts and directions with generous handwriting tolerances.
    /// `KanaShapeMatcher` is responsible for recognizing the overall shape.
    static func issue(actual: [[CGPoint]], reference: [[CGPoint]]) -> String? {
        guard !reference.isEmpty else { return nil }
        guard actual.count == reference.count else {
            return String(localized: "This kana has \(reference.count) strokes. You drew \(actual.count).")
        }
        let drawn = normalize(actual)
        let expected = normalize(reference)
        for index in expected.indices {
            guard let start = drawn[index].first, let end = drawn[index].last,
                  let target = expected[index].first, let targetEnd = expected[index].last else { continue }
            let distance = hypot(start.x - target.x, start.y - target.y)
            let otherStartCloser = expected.enumerated().contains { i, stroke in
                guard i != index, let other = stroke.first else { return false }
                return hypot(start.x - other.x, start.y - other.y) + 0.15 < distance
            }
            if distance > 0.36, otherStartCloser {
                return String(localized: "Check the starting point of stroke \(index + 1).")
            }
            let dx = end.x - start.x, dy = end.y - start.y
            let tx = targetEnd.x - target.x, ty = targetEnd.y - target.y
            let length = hypot(dx, dy), targetLength = hypot(tx, ty)
            if length > 0.12, targetLength > 0.12, (dx * tx + dy * ty) / (length * targetLength) < -0.2 {
                return String(localized: "Try the opposite direction for stroke \(index + 1).")
            }
        }
        return nil
    }

    private static func normalize(_ strokes: [[CGPoint]]) -> [[CGPoint]] {
        let points = strokes.flatMap { $0 }
        guard let minX = points.map(\.x).min(), let maxX = points.map(\.x).max(),
              let minY = points.map(\.y).min(), let maxY = points.map(\.y).max() else { return strokes }
        let scale = max(maxX - minX, maxY - minY, 0.0001)
        return strokes.map { $0.map { CGPoint(x: ($0.x - minX) / scale, y: ($0.y - minY) / scale) } }
    }
}
