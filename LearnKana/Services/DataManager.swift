import Foundation
import SwiftUI
import Combine

class DataManager: ObservableObject {
    static let shared = DataManager()
    
    @Published var progress: [String: PracticeState] = [:]
    
    private let progressKey = "kana_progress"
    
    init() {
        loadProgress()
    }
    
    func loadProgress() {
        if let data = UserDefaults.standard.data(forKey: progressKey),
           let decoded = try? JSONDecoder().decode([String: PracticeState].self, from: data) {
            self.progress = decoded
        }
    }
    
    func saveProgress() {
        if let encoded = try? JSONEncoder().encode(progress) {
            UserDefaults.standard.set(encoded, forKey: progressKey)
        }
    }
    
    func state(for kana: String) -> PracticeState {
        return progress[kana] ?? .new
    }
    
    func updateState(for kana: String, to state: PracticeState) {
        progress[kana] = state
        saveProgress()
    }
    
    func resetProgress() {
        progress = [:]
        saveProgress()
    }
    
    func getNeedsReview() -> [KanaCharacter] {
        return KanaData.allBasicKana.filter { progress[$0.kana] == .needsReview }
    }
    
    func getPracticedCount(for kanas: [KanaCharacter]) -> Int {
        return kanas.filter { 
            let state = progress[$0.kana]
            return state == .recalled || state == .copied || state == .traced || state == .needsReview
        }.count
    }
    
    // Selects characters for today's practice: prefers 'new', then 'needsReview'
    func getTodayPractice(count: Int = 5) -> [KanaCharacter] {
        var selected: [KanaCharacter] = []
        
        let review = getNeedsReview()
        selected.append(contentsOf: review)
        
        let newKanas = KanaData.allBasicKana.filter { progress[$0.kana] == nil || progress[$0.kana] == .new }
        
        for kana in newKanas {
            if selected.count < count {
                selected.append(kana)
            } else {
                break
            }
        }
        
        // If we still don't have enough (user finished everything), just add some random ones
        if selected.count < count {
            let practiced = KanaData.allBasicKana.filter { !selected.contains($0) }.shuffled()
            for kana in practiced {
                if selected.count < count {
                    selected.append(kana)
                } else {
                    break
                }
            }
        }
        
        return Array(selected.prefix(count))
    }
}
