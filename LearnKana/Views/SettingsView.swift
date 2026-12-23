import SwiftUI

private typealias D = LingraphDesign

struct SettingsView: View {
    @AppStorage(Settings.preferredScript) private var preferredRaw = KanaScript.hiragana.rawValue
    @AppStorage(Settings.newPerDay) private var newPerDay = 5
    @AppStorage(Settings.includeWriting) private var includeWriting = true
    @AppStorage(Settings.autoplayAudio) private var autoplayAudio = true
    @AppStorage(Settings.showRomajiHints) private var showRomaji = true
    @AppStorage(Settings.guideLines) private var guideLines = true
    @AppStorage(Settings.strictness) private var strictness = "Easy"
    @AppStorage(Settings.haptics) private var haptics = true
    @State private var confirmReset = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: D.Spacing.large) {
                        VStack(alignment: .leading, spacing: D.Spacing.xSmall) {
                            Text(verbatim: "Learn Kana").font(D.Typography.screenTitle).foregroundStyle(D.Colors.label)
                            Text("Let's learn to read, hear and write Japanese kana — a few minutes a day.")
                                .font(D.Typography.subheadline).foregroundStyle(D.Colors.labelSecondary)
                        }
                        Spacer(minLength: 0)
                        if !typeSize.isAccessibilitySize { NoriMascot(mood: .greeting).frame(width: 92, height: 92) }
                    }
                    .listRowBackground(ZStack { D.Illustration.lavender; SeigaihaPattern() })
                    .accessibilityElement(children: .combine)
                }

                Section {
                    Picker("Start with", selection: $preferredRaw) {
                        ForEach(KanaScript.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    Picker("New kana per day", selection: $newPerDay) {
                        Text("3 · Relaxed").tag(3)
                        Text("5 · Steady").tag(5)
                        Text("8 · Fast").tag(8)
                        Text("10 · Intense").tag(10)
                    }
                    Toggle("Handwriting in sessions", isOn: $includeWriting)
                    Toggle("Play sounds automatically", isOn: $autoplayAudio)
                } header: {
                    Text("Learning")
                } footer: {
                    Text("Reviews are scheduled with spaced repetition: kana you know well come back less often.")
                }

                Section {
                    Toggle("Guide lines on the canvas", isOn: $guideLines)
                    Picker("Writing check", selection: $strictness) {
                        Text("Gentle").tag("Easy")
                        Text("Strict").tag("Normal")
                    }
                    Toggle("Show romaji in the chart", isOn: $showRomaji)
                } header: {
                    Text("Writing")
                } footer: {
                    Text("Handwriting is read on your device. Nothing you draw leaves your phone.")
                }

                Section("Feedback") {
                    Toggle("Haptics", isOn: $haptics)
                    LabeledContent("Japanese voice") {
                        Text(Speech.shared.isAvailable ? "Installed" : "Not installed")
                            .foregroundStyle(Speech.shared.isAvailable ? D.Colors.success : D.Colors.warning)
                    }
                    Button("Test pronunciation") { Speech.shared.speak(text: "あいうえお") }
                }

                Section {
                    Button("Reset all progress", role: .destructive) { confirmReset = true }
                } footer: {
                    Text("Your progress is stored only on this device.")
                }

                Section("About") {
                    LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–")
                    Link("Stroke-order data: KanjiVG (CC BY-SA 3.0)", destination: URL(string: "https://kanjivg.tagaini.net/")!)
                    Text("Mnemonics and example words written for Learn Kana. Pronunciation uses Apple's built-in Japanese voice.")
                        .font(D.Typography.footnote).foregroundStyle(D.Colors.labelSecondary)
                }
            }
            .navigationTitle("Settings")
            .confirmationDialog("Reset all progress?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Reset progress", role: .destructive) { ProgressStore.shared.reset() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Every learned kana, review and streak day will be erased. This can't be undone.")
            }
        }
    }
}
