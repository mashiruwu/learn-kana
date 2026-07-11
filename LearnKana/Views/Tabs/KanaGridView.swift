import SwiftUI

struct KanaGridView: View {
    @StateObject private var dataManager = DataManager.shared
    
    let columns = [
        GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())
    ]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Hiragana")
                        .font(.title2.weight(.bold))
                        .padding(.horizontal)
                    
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(KanaData.basicHiragana) { kana in
                            kanaCell(for: kana)
                        }
                    }
                    .padding(.horizontal)
                    
                    Text("Katakana")
                        .font(.title2.weight(.bold))
                        .padding(.horizontal)
                        .padding(.top, 16)
                    
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(KanaData.basicKatakana) { kana in
                            kanaCell(for: kana)
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Kana")
            .onAppear {
                dataManager.loadProgress()
            }
        }
    }
    
    @ViewBuilder
    private func kanaCell(for kana: KanaCharacter) -> some View {
        let state = dataManager.state(for: kana.kana)
        
        VStack(spacing: 4) {
            Text(kana.kana)
                .font(.title2)
            Text(kana.romaji)
                .font(.caption)
                .foregroundColor(.secondary)
            
            // Status Indicator
            statusIcon(for: state)
        }
        .frame(height: 80)
        .frame(maxWidth: .infinity)
        .background(backgroundColor(for: state))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
    
    @ViewBuilder
    private func statusIcon(for state: PracticeState) -> some View {
        switch state {
        case .new:
            Circle().stroke(Color.gray.opacity(0.3), lineWidth: 2).frame(width: 12, height: 12)
        case .traced, .copied:
            Circle().fill(Color.blue.opacity(0.5)).frame(width: 12, height: 12)
        case .recalled:
            Image(systemName: "checkmark.circle.fill").foregroundColor(.green).font(.system(size: 12))
        case .needsReview:
            Image(systemName: "exclamationmark.circle.fill").foregroundColor(.orange).font(.system(size: 12))
        }
    }
    
    private func backgroundColor(for state: PracticeState) -> Color {
        switch state {
        case .new: return Color(uiColor: .secondarySystemBackground)
        case .traced, .copied: return Color.blue.opacity(0.1)
        case .recalled: return Color.green.opacity(0.1)
        case .needsReview: return Color.orange.opacity(0.1)
        }
    }
}
