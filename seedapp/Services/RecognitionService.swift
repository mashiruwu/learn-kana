import Foundation
import Vision
import UIKit

class RecognitionService {
    
    enum RecognitionError: Error {
        case imagePreparationFailed
        case unreadable
    }
    
    struct RecognitionResult {
        let isCorrect: Bool
        let recognizedString: String?
    }
    
    static func checkDrawing(image: UIImage, currentKana: String, completion: @escaping (Result<RecognitionResult, RecognitionError>) -> Void) {
        guard let cgImage = image.cgImage else {
            completion(.failure(.imagePreparationFailed))
            return
        }
        
        // Vision text recognition configured for Japanese
        let request = VNRecognizeTextRequest { request, error in
            if let _ = error {
                completion(.failure(.unreadable))
                return
            }
            
            guard let observations = request.results as? [VNRecognizedTextObservation], !observations.isEmpty else {
                completion(.failure(.unreadable))
                return
            }
            
            var allCandidates: [String] = []
            for obs in observations {
                let candidates = obs.topCandidates(5).map { $0.string }
                allCandidates.append(contentsOf: candidates)
            }
            
            let combined = allCandidates.joined().trimmingCharacters(in: .whitespacesAndNewlines)
            
            let isCorrect = KanaMatcher.evaluateRecognition(currentKana: currentKana, combined: combined, candidates: allCandidates)
            
            // Try to pick the most likely recognized string to show the user
            let topCandidate = observations.first?.topCandidates(1).first?.string
            
            completion(.success(RecognitionResult(isCorrect: isCorrect, recognizedString: topCandidate ?? combined)))
        }
        
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["ja-JP"]
        
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try handler.perform([request])
            } catch {
                completion(.failure(.unreadable))
            }
        }
    }
}
