import CoreGraphics
import Foundation
import PencilKit

enum DrawingGuideIssue {
    case tooSmall
    case tooLarge
    case offCenter
    case tooFewStrokes
    
    var title: String {
        switch self {
        case .tooSmall:
            return String(localized: "Draw it bigger.")
        case .tooLarge:
            return String(localized: "Stay inside the guide.")
        case .offCenter:
            return String(localized: "Center it on the guide lines.")
        case .tooFewStrokes:
            return String(localized: "Add a little more shape.")
        }
    }
    
    var message: String {
        switch self {
        case .tooSmall:
            return String(localized: "Use more of the box so the character reaches the guide area.")
        case .tooLarge:
            return String(localized: "Keep the strokes inside the dashed guide.")
        case .offCenter:
            return String(localized: "Place the character around the crossing guide lines.")
        case .tooFewStrokes:
            return String(localized: "Draw the full kana before checking.")
        }
    }
}

struct DrawingGuideAnalyzer {
    struct Metrics {
        let bounds: CGRect
        let widthRatio: CGFloat
        let heightRatio: CGFloat
        let centerOffsetRatio: CGFloat
        let strokeCount: Int
    }
    
    static func evaluate(drawing: PKDrawing, canvasSize: CGSize, strictness: String) -> DrawingGuideIssue? {
        guard canvasSize.width > 0, canvasSize.height > 0 else { return nil }
        guard !drawing.strokes.isEmpty else { return .tooFewStrokes }
        
        let metrics = metrics(for: drawing, canvasSize: canvasSize)
        let normalMode = strictness == "Normal"
        let minimumCoverage: CGFloat = normalMode ? 0.24 : 0.18
        let centerTolerance: CGFloat = 0.24
        let guideSlackRatio: CGFloat = 0.03
        let allowedBounds = guideRect(in: canvasSize).insetBy(
            dx: -canvasSize.width * guideSlackRatio,
            dy: -canvasSize.height * guideSlackRatio
        )
        
        let largestAxisRatio = max(metrics.widthRatio, metrics.heightRatio)
        let smallestAxisRatio = min(metrics.widthRatio, metrics.heightRatio)
        
        if metrics.strokeCount == 1 && largestAxisRatio < 0.18 {
            return .tooFewStrokes
        }
        
        if largestAxisRatio < minimumCoverage || smallestAxisRatio < 0.06 {
            return .tooSmall
        }
        
        // The matcher ignores size and position, so staying on the guide is only asked for in Normal mode.
        guard normalMode else { return nil }

        if !allowedBounds.contains(metrics.bounds) {
            return .tooLarge
        }
        
        if metrics.centerOffsetRatio > centerTolerance {
            return .offCenter
        }
        
        return nil
    }
    
    static func guideRect(in size: CGSize) -> CGRect {
        let insetX = size.width * 0.12
        let insetY = size.height * 0.10
        return CGRect(x: insetX, y: insetY, width: size.width - insetX * 2, height: size.height - insetY * 2)
    }
    
    private static func metrics(for drawing: PKDrawing, canvasSize: CGSize) -> Metrics {
        let bounds = drawing.bounds
        let canvasCenter = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
        let drawingCenter = CGPoint(x: bounds.midX, y: bounds.midY)
        let centerDistance = hypot(drawingCenter.x - canvasCenter.x, drawingCenter.y - canvasCenter.y)
        let canvasDiagonal = hypot(canvasSize.width, canvasSize.height)
        
        return Metrics(
            bounds: bounds,
            widthRatio: bounds.width / canvasSize.width,
            heightRatio: bounds.height / canvasSize.height,
            centerOffsetRatio: centerDistance / canvasDiagonal,
            strokeCount: drawing.strokes.count
        )
    }
}
