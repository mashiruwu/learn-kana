import CoreGraphics
import Foundation
import PencilKit
import Testing
@testable import LearnKana

struct StrokeOrderTests {
    @Test func widgetLinkRoundTrips() throws {
        let url = try #require(KanaLink.url(for: "きゃ"))
        #expect(KanaLink.character(from: url)?.kana == "きゃ")
        #expect(KanaLink.character(from: URL(string: "lingraph://write?kana=invalid")!) == nil)
    }

    @Test func everyKanaHasReferenceStrokes() {
        for kana in KanaCatalog.all {
            let reference = StrokeOrder.reference(for: kana.kana)
            #expect(!reference.isEmpty, "Missing \(kana.kana)")
            #expect(reference.allSatisfy { $0.count >= 2 })
        }
    }

    @Test func correctPathsAndReversedPaths() throws {
        let reference = StrokeOrder.reference(for: "シ")
        try #require(reference.count == 3)
        #expect(StrokeOrder.issue(actual: reference, reference: reference) == nil)
        var reversed = reference
        reversed[2].reverse()
        #expect(StrokeOrder.issue(actual: reversed, reference: reference) != nil)
        #expect(StrokeOrder.issue(actual: Array(reference.dropLast()), reference: reference) != nil)
    }

    @Test func firstTracesNeedNoProgress() {
        for script in KanaScript.allCases {
            let plan = SessionPlanner.firstTraces(script: script)
            #expect(plan.steps.count == 5)
            #expect(plan.kind == .practice(.write))
            #expect(plan.steps.allSatisfy { if case .write(let kana, let trace) = $0 { trace && kana.script == script } else { false } })
        }
    }

    @MainActor @Test func undoRemovesOnlyTheLastStroke() {
        let model = WriteModel()
        model.undo()
        #expect(!model.hasInk)
        let strokes = [CGFloat(10), 60].map { x in
            PKStroke(ink: PKInk(.pen), path: PKStrokePath(controlPoints: [CGPoint(x: x, y: 10), CGPoint(x: x, y: 90)].map {
                PKStrokePoint(location: $0, timeOffset: 0, size: CGSize(width: 9, height: 9), opacity: 1, force: 1, azimuth: 0, altitude: 0)
            }, creationDate: .now))
        }
        model.drawing = PKDrawing(strokes: strokes)
        model.undo()
        #expect(model.strokeCount == 1)
    }
}
