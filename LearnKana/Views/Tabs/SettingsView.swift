import SwiftUI

struct SettingsView: View {
    @AppStorage("easyMode") private var easyMode = true
    @AppStorage("showRomaji") private var showRomaji = true
    @AppStorage("canvasGrid") private var canvasGrid = true
    @AppStorage("hapticsEnabled") private var hapticsEnabled = true
    @AppStorage("strictnessMode") private var strictnessMode = "Easy"
    
    @State private var showingResetAlert = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Practice Settings"), footer: Text("Easy mode adds faint outlines to help you trace. Strictness controls how closely drawings should fit the guide box before recognition runs.")) {
                    Toggle("Easy Mode (Tracing)", isOn: $easyMode)
                    Toggle("Show Romaji", isOn: $showRomaji)
                    Toggle("Canvas Grid Lines", isOn: $canvasGrid)
                    Toggle("Haptic Feedback", isOn: $hapticsEnabled)
                    
                    Picker("Strictness", selection: $strictnessMode) {
                        Text("Easy").tag("Easy")
                        Text("Normal").tag("Normal")
                    }
                }
                
                Section {
                    Button(role: .destructive, action: {
                        showingResetAlert = true
                    }) {
                        Text("Reset All Progress")
                    }
                }
            }
            .navigationTitle("Settings")
            .alert("Reset Progress?", isPresented: $showingResetAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Reset", role: .destructive) {
                    DataManager.shared.resetProgress()
                }
            } message: {
                Text("This will erase all your practice history. This action cannot be undone.")
            }
        }
    }
}
