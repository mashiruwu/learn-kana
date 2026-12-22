import Foundation

struct KanaMatcher {
    static func evaluateRecognition(currentKana: String, combined: String, candidates: [String]) -> Bool {
        let trimmedCombined = combined.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedCombined.isEmpty else { return false }
        
        let targets = kanaAlternates(for: currentKana)
        
        // 1) Exact containment in combined string
        if targets.contains(where: { trimmedCombined.contains($0) }) {
            return true
        }
        
        // 2) Exact containment in any candidate
        if candidates.contains(where: { candidate in
            targets.contains(where: { candidate.contains($0) })
        }) {
            return true
        }
        
        // 3) Romaji tolerance
        if let romaji = romajiForKana(currentKana) {
            let romajiLower = romaji.lowercased()
            if candidates.contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == romajiLower }) {
                return true
            }
        }
        
        let strictness = UserDefaults.standard.string(forKey: "strictnessMode") ?? "Easy"
        let maxDistance = strictness == "Easy" && currentKana.count > 1 ? 1 : 0
        
        // 4) Fuzzy matching on kana-only contents with small edit distance
        if containsFuzzyMatch(in: candidates, targets: targets, maxDistance: maxDistance) {
            return true
        }
        
        return false
    }
    
    // Accept both hiragana and katakana equivalents for single-character targets
    static func kanaAlternates(for kana: String) -> [String] {
        var set: Set<String> = [kana]
        if let alt = hiraganaKatakanaSwap(for: kana) {
            set.insert(alt)
        }
        if let character = KanaCatalog.character(kana), let other = KanaCatalog.counterpart(of: character) {
            set.insert(other.kana)
        }
        return Array(set)
    }
    
    static func hiraganaKatakanaSwap(for s: String) -> String? {
        guard s.count == 1, let scalar = s.unicodeScalars.first else { return nil }
        let v = scalar.value
        if (0x3041...0x3096).contains(v) {
            let delta: UInt32 = 0x30A1 - 0x3041
            if let newScalar = UnicodeScalar(v + delta) {
                return String(Character(newScalar))
            }
        } else if (0x30A1...0x30F6).contains(v) {
            let delta: UInt32 = 0x30A1 - 0x3041
            if let newScalar = UnicodeScalar(v - delta) {
                return String(Character(newScalar))
            }
        }
        return nil
    }
    
    static func romajiForKana(_ kana: String) -> String? {
        return KanaCatalog.character(kana)?.romaji
    }
    
    static func kanaOnly(from s: String) -> String {
        let filtered = s.unicodeScalars.filter { scalar in
            let v = scalar.value
            return (0x3040...0x309F).contains(v) || (0x30A0...0x30FF).contains(v) || (0xFF66...0xFF9D).contains(v)
        }
        return String(String.UnicodeScalarView(filtered))
    }
    
    static func containsFuzzyMatch(in strings: [String], targets: [String], maxDistance: Int) -> Bool {
        let kanaStrings = strings.map { kanaOnly(from: $0) }.filter { !$0.isEmpty }
        for s in kanaStrings {
            for t in targets {
                if s.contains(t) { return true }
                let tCount = t.count
                if tCount == 0 { continue }
                if s.count >= tCount {
                    var idx = s.startIndex
                    while idx < s.endIndex {
                        guard let end = s.index(idx, offsetBy: tCount, limitedBy: s.endIndex) else { break }
                        if s.distance(from: idx, to: end) < tCount { break }
                        let sub = String(s[idx..<end])
                        if levenshtein(sub, t) <= maxDistance {
                            return true
                        }
                        if end == s.endIndex { break }
                        idx = s.index(after: idx)
                    }
                } else {
                    if levenshtein(s, t) <= maxDistance { return true }
                }
            }
        }
        return false
    }
    
    static func levenshtein(_ lhs: String, _ rhs: String) -> Int {
        let a = Array(lhs)
        let b = Array(rhs)
        let n = a.count
        let m = b.count
        if n == 0 { return m }
        if m == 0 { return n }
        var dist = Array(repeating: Array(repeating: 0, count: m + 1), count: n + 1)
        for i in 0...n { dist[i][0] = i }
        for j in 0...m { dist[0][j] = j }
        for i in 1...n {
            for j in 1...m {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                dist[i][j] = min(
                    dist[i - 1][j] + 1,      // deletion
                    dist[i][j - 1] + 1,      // insertion
                    dist[i - 1][j - 1] + cost // substitution
                )
            }
        }
        return dist[n][m]
    }
}
