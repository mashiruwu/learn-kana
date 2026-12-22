import CoreGraphics
import Foundation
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
}
