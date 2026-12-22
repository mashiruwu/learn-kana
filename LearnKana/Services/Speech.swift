import AVFoundation
import UIKit

/// Japanese pronunciation with the system's on-device voice. No network, no recordings to ship.
@MainActor
final class Speech {
    static let shared = Speech()
    private let synthesizer = AVSpeechSynthesizer()

    /// The best installed Japanese voice (premium/enhanced first), if any.
    private(set) lazy var voice: AVSpeechSynthesisVoice? = {
        let voices = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("ja") }
        return voices.max { $0.quality.rawValue < $1.quality.rawValue } ?? AVSpeechSynthesisVoice(language: "ja-JP")
    }()

    var isAvailable: Bool { voice != nil }

    func speak(_ kana: KanaCharacter) { speak(text: Self.spokenText(for: kana)) }

    func speak(text: String) {
        guard let voice else { return }
        configureSession()
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.8
        synthesizer.speak(utterance)
    }

    /// を on its own is read "wo" by some voices; Japanese pronounces it "o". ぢ/づ are read like じ/ず.
    static func spokenText(for kana: KanaCharacter) -> String {
        switch kana.kana {
        case "を": "お"
        case "ヲ": "オ"
        default: kana.kana
        }
    }

    private func configureSession() {
        // Plays with the silent switch on, mixes politely with other audio.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
    }
}

enum Haptics {
    static func play(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard UserDefaults.standard.object(forKey: Settings.haptics) as? Bool ?? true else { return }
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
}

/// UserDefaults keys for settings, shared by @AppStorage call sites.
enum Settings {
    static let onboarded = "hasSeenOnboarding"
    static let preferredScript = "preferredScript"
    static let newPerDay = "newPerDay"
    static let includeWriting = "includeWriting"
    static let showRomajiHints = "showRomaji"
    static let guideLines = "canvasGrid"
    static let strictness = "strictnessMode"
    static let haptics = "hapticsEnabled"
    static let autoplayAudio = "autoplayAudio"
}
