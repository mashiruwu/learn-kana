import PencilKit
import SwiftUI

/// PencilKit canvas for finger or Apple Pencil. Ink adapts to light/dark through PencilKit's own colour inversion.
struct DrawingCanvasView: UIViewRepresentable {
    @Binding var drawing: PKDrawing

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.drawingPolicy = .anyInput
        canvas.delegate = context.coordinator
        canvas.tool = PKInkingTool(.pen, color: .black, width: 9)
        canvas.isAccessibilityElement = true
        canvas.accessibilityLabel = String(localized: "Writing canvas")
        canvas.accessibilityHint = String(localized: "Draw the kana with your finger or Apple Pencil.")
        return canvas
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        context.coordinator.parent = self
        if uiView.drawing != drawing {
            context.coordinator.isUpdatingFromSwiftUI = true
            uiView.drawing = drawing
            context.coordinator.isUpdatingFromSwiftUI = false
        }
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var parent: DrawingCanvasView
        var isUpdatingFromSwiftUI = false

        init(_ parent: DrawingCanvasView) { self.parent = parent }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            guard !isUpdatingFromSwiftUI else { return }
            let updated = canvasView.drawing
            DispatchQueue.main.async { [weak self] in
                guard let self, self.parent.drawing != updated else { return }
                self.parent.drawing = updated
            }
        }
    }
}
