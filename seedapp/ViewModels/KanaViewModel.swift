import SwiftUI
import PencilKit
import Combine

enum PracticeMode {
    case trace
    case copy
    case recall
}

@MainActor
class KanaViewModel: ObservableObject {
    @Published var sessionKanas: [KanaCharacter] = []
    @Published var currentIndex: Int = 0
    
    @Published var currentMode: PracticeMode = .trace
    @Published var wrongAttempts: Int = 0
    @Published var showHint: Bool = false
    
    @Published var drawing: PKDrawing = PKDrawing() {
        didSet {
            canCheckDrawing = !drawing.strokes.isEmpty
        }
    }
    
    @Published var isChecking: Bool = false
    @Published var resultText: String? = nil
    @Published var resultSubText: String? = nil
    @Published var resultColor: Color = .primary
    @Published var canCheckDrawing: Bool = false
    
    @Published var isSessionComplete: Bool = false
    
    // For session summary tracking
    var charactersImproved: Set<String> = []
    var charactersNeedsReview: Set<String> = []
    
    var currentKana: KanaCharacter? {
        guard sessionKanas.indices.contains(currentIndex) else { return nil }
        return sessionKanas[currentIndex]
    }
    
    func startSession(with kanas: [KanaCharacter]) {
        self.sessionKanas = kanas
        self.currentIndex = 0
        self.currentMode = .trace
        self.wrongAttempts = 0
        self.showHint = false
        self.isSessionComplete = false
        self.charactersImproved.removeAll()
        self.charactersNeedsReview.removeAll()
        clearDrawing()
    }
    
    func clearDrawing() {
        drawing = PKDrawing()
        canCheckDrawing = false
        resultText = nil
        resultSubText = nil
        resultColor = .primary
    }
    
    func enableHint() {
        showHint = true
    }
    
    func nextModeOrKana() {
        guard let kana = currentKana else { return }
        
        // Progress state
        switch currentMode {
        case .trace:
            currentMode = .copy
            DataManager.shared.updateState(for: kana.kana, to: .traced)
        case .copy:
            currentMode = .recall
            DataManager.shared.updateState(for: kana.kana, to: .copied)
        case .recall:
            DataManager.shared.updateState(for: kana.kana, to: .recalled)
            charactersImproved.insert(kana.kana)
            
            // Move to next character
            if currentIndex + 1 < sessionKanas.count {
                currentIndex += 1
                currentMode = .trace
            } else {
                isSessionComplete = true
            }
        }
        
        wrongAttempts = 0
        showHint = false
        clearDrawing()
    }
    
    func checkDrawing(canvasSize: CGSize) {
        guard canvasSize.width > 0, canvasSize.height > 0 else { return }
        guard let kana = currentKana else { return }
        guard !drawing.strokes.isEmpty else {
            showUnreadable()
            return
        }
        
        let strictness = UserDefaults.standard.string(forKey: "strictnessMode") ?? "Easy"
        if let guideIssue = DrawingGuideAnalyzer.evaluate(drawing: drawing, canvasSize: canvasSize, strictness: strictness) {
            showGuideIssue(guideIssue)
            return
        }
        
        isChecking = true
        resultText = nil
        resultSubText = nil
        
        // Convert drawing to UIImage with white background for Vision
        let drawnImage = drawing.image(from: CGRect(origin: .zero, size: canvasSize), scale: 1.0)
        let renderer = UIGraphicsImageRenderer(size: canvasSize)
        let image = renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: canvasSize))
            drawnImage.draw(in: CGRect(origin: .zero, size: canvasSize))
        }
        
        let targetKana = kana.kana
        
        RecognitionService.checkDrawing(image: image, currentKana: targetKana) { [weak self] result in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isChecking = false
                
                switch result {
                case .success(let recResult):
                    if recResult.isCorrect {
                        self.markCorrect(recognized: recResult.recognizedString)
                    } else {
                        self.markIncorrect(recognized: recResult.recognizedString)
                    }
                case .failure:
                    self.showUnreadable()
                }
            }
        }
    }
    
    private func markCorrect(recognized: String?) {
        resultText = "Nice! That looks like \(currentKana?.kana ?? "")."
        if let rec = recognized, !rec.isEmpty {
            resultSubText = "Recognized as: \(rec)\nConfidence: Good"
        } else {
            resultSubText = "Confidence: Good"
        }
        resultColor = .green
        if let kana = currentKana?.kana {
            charactersNeedsReview.remove(kana)
        }
        notify(.success)
    }
    
    private func markIncorrect(recognized: String?) {
        wrongAttempts += 1
        
        if wrongAttempts >= 2 {
            if let kana = currentKana?.kana {
                DataManager.shared.updateState(for: kana, to: .needsReview)
                charactersNeedsReview.insert(kana)
                charactersImproved.remove(kana)
            }
        }
        
        if let rec = recognized, !rec.isEmpty {
            resultText = "This looked like \(rec), but the target was \(currentKana?.kana ?? "")."
        } else {
            resultText = "Almost there — this looked close."
        }
        
        resultSubText = "Try again slowly."
        resultColor = .orange
        notify(.error)
    }
    
    private func showUnreadable() {
        resultText = "Couldn't read it."
        resultSubText = "Try drawing bigger and clearer."
        resultColor = .red
        notify(.warning)
    }
    
    private func showGuideIssue(_ issue: DrawingGuideIssue) {
        resultText = issue.title
        resultSubText = issue.message
        resultColor = .orange
        notify(.warning)
    }
    
    private func notify(_ feedbackType: UINotificationFeedbackGenerator.FeedbackType) {
        let hasSetting = UserDefaults.standard.object(forKey: "hapticsEnabled") != nil
        let hapticsEnabled = hasSetting ? UserDefaults.standard.bool(forKey: "hapticsEnabled") : true
        guard hapticsEnabled else { return }
        
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(feedbackType)
    }
}
