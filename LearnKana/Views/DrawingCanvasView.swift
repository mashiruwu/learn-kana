import SwiftUI
import PencilKit

struct DrawingCanvasView: UIViewRepresentable {
    @Binding var drawing: PKDrawing
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        // Make the background transparent so we can style the container in SwiftUI
        canvas.backgroundColor = .clear
        canvas.isOpaque = false
        canvas.drawingPolicy = .anyInput
        canvas.allowsFingerDrawing = true
        canvas.delegate = context.coordinator
        
        // Use a dynamic color that works on the canvas background
        canvas.tool = PKInkingTool(.pen, color: .black, width: 8)
        
        return canvas
    }
    
    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        if uiView.drawing != drawing {
            context.coordinator.isUpdatingFromSwiftUI = true
            uiView.drawing = drawing
            context.coordinator.isUpdatingFromSwiftUI = false
        }
        
        if !(uiView.tool is PKInkingTool) {
            uiView.tool = PKInkingTool(.pen, color: .black, width: 8)
        }
    }
    
    class Coordinator: NSObject, PKCanvasViewDelegate {
        var parent: DrawingCanvasView
        var isUpdatingFromSwiftUI = false
        
        init(_ parent: DrawingCanvasView) {
            self.parent = parent
        }
        
        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            guard !isUpdatingFromSwiftUI else { return }
            
            let updatedDrawing = canvasView.drawing
            DispatchQueue.main.async { [parent] in
                if parent.drawing != updatedDrawing {
                    parent.drawing = updatedDrawing
                }
            }
        }
    }
}
