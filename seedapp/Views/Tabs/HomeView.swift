import SwiftUI

struct HomeView: View {
    @StateObject private var dataManager = DataManager.shared
    @State private var showingPractice = false
    @State private var sessionKanas: [KanaCharacter] = []
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    
                    // Welcome & Today's Practice
                    VStack(alignment: .leading, spacing: 16) {
                        Text("What should I practice now?")
                            .font(.title2.weight(.bold))
                        
                        VStack(spacing: 16) {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text("Today's Practice")
                                        .font(.headline)
                                    Text("5 characters · ~3 minutes")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                            
                            let kanas = dataManager.getTodayPractice()
                            Text(kanas.map { $0.kana }.joined(separator: "  "))
                                .font(.title)
                                .foregroundColor(.indigo)
                            
                            Button(action: {
                                sessionKanas = kanas
                                showingPractice = true
                            }) {
                                Text("Start Practice")
                                    .font(.headline.weight(.bold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 50)
                                    .background(Color.indigo)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                        }
                        .padding()
                        .background(Color(uiColor: .secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    
                    // Progress Summary
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Continue")
                            .font(.title3.weight(.bold))
                        
                        VStack(spacing: 16) {
                            HStack {
                                Text("Hiragana")
                                Spacer()
                                Text("\(dataManager.getPracticedCount(for: KanaData.basicHiragana))/\(KanaData.basicHiragana.count) practiced")
                                    .foregroundColor(.secondary)
                            }
                            Divider()
                            HStack {
                                Text("Katakana")
                                Spacer()
                                Text("\(dataManager.getPracticedCount(for: KanaData.basicKatakana))/\(KanaData.basicKatakana.count) practiced")
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding()
                        .background(Color(uiColor: .secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    
                    // Needs Review Section
                    let reviewKanas = dataManager.getNeedsReview()
                    if !reviewKanas.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Needs Review")
                                .font(.title3.weight(.bold))
                                .foregroundColor(.orange)
                            
                            HStack {
                                Text(reviewKanas.map { $0.kana }.joined(separator: "  "))
                                    .font(.title2)
                                Spacer()
                                Button(action: {
                                    sessionKanas = Array(reviewKanas.prefix(5))
                                    showingPractice = true
                                }) {
                                    Text("Review Mistakes")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 8)
                                        .background(Color.orange)
                                        .clipShape(Capsule())
                                }
                            }
                            .padding()
                            .background(Color.orange.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }
                    
                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Home")
            .fullScreenCover(isPresented: $showingPractice, onDismiss: {
                dataManager.loadProgress() // Refresh data when coming back
            }) {
                PracticeSessionView(kanasToPractice: sessionKanas)
            }
        }
    }
}
