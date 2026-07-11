import SwiftUI

struct PracticeSessionView: View {
    @StateObject private var viewModel = KanaViewModel()
    @Environment(\.dismiss) var dismiss
    
    // User Settings
    @AppStorage("easyMode") private var easyMode = true
    @AppStorage("showRomaji") private var showRomaji = true
    @AppStorage("canvasGrid") private var canvasGrid = true
    @AppStorage("strictnessMode") private var strictnessMode = "Easy"
    
    @State private var canvasSize: CGSize = .zero
    var kanasToPractice: [KanaCharacter]
    
    var body: some View {
        ZStack {
            LinearGradient(
                gradient: Gradient(colors: [Color(uiColor: .systemIndigo), Color(uiColor: .systemPurple)]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            if viewModel.isSessionComplete {
                SessionSummaryView(
                    improved: Array(viewModel.charactersImproved),
                    needsReview: Array(viewModel.charactersNeedsReview),
                    onPracticeAgain: { viewModel.startSession(with: kanasToPractice) },
                    onDone: { dismiss() }
                )
            } else if let kana = viewModel.currentKana {
                VStack(spacing: 24) {
                    // Header
                    headerView(for: kana)
                    
                    // Progress
                    progressView
                    
                    // Canvas
                    canvasCard(for: kana)
                    
                    // Result & Controls
                    Spacer()
                    controlsView
                    Spacer()
                }
            }
        }
        .onAppear {
            viewModel.startSession(with: kanasToPractice)
        }
    }
    
    // MARK: - Subviews
    
    @ViewBuilder
    private func headerView(for kana: KanaCharacter) -> some View {
        VStack(spacing: 8) {
            Text(modeTitle)
                .font(.title3.weight(.medium))
                .foregroundColor(.white.opacity(0.9))
            
            if viewModel.currentMode == .recall {
                Text("Write: \(showRomaji ? kana.romaji : "?")")
                    .font(.system(size: 60, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.bottom, 8)
            } else {
                Text(showRomaji ? "\(kana.kana) (\(kana.romaji))" : kana.kana)
                    .font(.system(size: 60, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 4)
                    .padding(.bottom, 8)
            }
        }
        .padding(.top, 20)
    }
    
    private var modeTitle: String {
        switch viewModel.currentMode {
        case .trace: return "Trace"
        case .copy: return "Copy"
        case .recall: return "Recall"
        }
    }
    
    private var progressView: some View {
        VStack(spacing: 8) {
            ProgressView(value: Double(viewModel.currentIndex + 1), total: Double(viewModel.sessionKanas.count))
                .tint(.white)
                .background(Color.white.opacity(0.3))
                .clipShape(Capsule())
                .frame(maxWidth: 320)
            
            Text("\(viewModel.currentIndex + 1) of \(viewModel.sessionKanas.count)")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.white.opacity(0.8))
        }
    }
    
    @ViewBuilder
    private func canvasCard(for kana: KanaCharacter) -> some View {
        GeometryReader { geo in
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white.opacity(0.96))
                    .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: 10)
                
                if canvasGrid {
                    gridLines(geometry: geo)
                }
                
                // Mode-specific visuals
                if (viewModel.currentMode == .trace && easyMode) || viewModel.showHint {
                    VStack {
                        Spacer()
                        Text(kana.kana)
                            .font(.system(size: 220, weight: .light, design: .rounded))
                            .foregroundColor(Color.gray.opacity(0.15))
                            .allowsHitTesting(false)
                        Spacer()
                        if viewModel.showHint {
                            Text("Tip: Draw left to right, top to bottom.")
                                .font(.footnote)
                                .foregroundColor(.gray.opacity(0.6))
                                .padding(.bottom, 16)
                        }
                    }
                } else if viewModel.currentMode == .copy {
                    VStack {
                        HStack {
                            Text(kana.kana)
                                .font(.system(size: 40, weight: .medium, design: .rounded))
                                .foregroundColor(Color.gray.opacity(0.4))
                                .padding()
                            Spacer()
                        }
                        Spacer()
                    }
                    .allowsHitTesting(false)
                }
                
                DrawingCanvasView(drawing: $viewModel.drawing)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(2)
            }
            .onAppear { canvasSize = geo.size }
            .onChange(of: geo.size) { _, newSize in
                canvasSize = newSize
            }
        }
        .frame(height: 340)
        .padding(.horizontal, 24)
    }
    
    private func gridLines(geometry: GeometryProxy) -> some View {
        Path { path in
            let width = geometry.size.width
            let height = geometry.size.height
            let guideRect = DrawingGuideAnalyzer.guideRect(in: geometry.size)
            
            path.addRoundedRect(in: guideRect, cornerSize: CGSize(width: 18, height: 18))
            path.move(to: CGPoint(x: width / 2, y: 0))
            path.addLine(to: CGPoint(x: width / 2, y: height))
            path.move(to: CGPoint(x: 0, y: height / 2))
            path.addLine(to: CGPoint(x: width, y: height / 2))
            
            if strictnessMode == "Normal" {
                path.move(to: CGPoint(x: guideRect.minX, y: guideRect.minY))
                path.addLine(to: CGPoint(x: guideRect.maxX, y: guideRect.maxY))
                path.move(to: CGPoint(x: guideRect.maxX, y: guideRect.minY))
                path.addLine(to: CGPoint(x: guideRect.minX, y: guideRect.maxY))
            }
        }
        .stroke(style: StrokeStyle(lineWidth: 2, dash: [8, 8]))
        .foregroundColor(Color.gray.opacity(0.3))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
    
    @ViewBuilder
    private var controlsView: some View {
        VStack(spacing: 24) {
            // Feedback
            if let resultText = viewModel.resultText {
                VStack(spacing: 4) {
                    Text(resultText)
                        .font(.headline.weight(.bold))
                        .foregroundColor(viewModel.resultColor)
                    if let subText = viewModel.resultSubText {
                        Text(subText)
                            .font(.subheadline)
                            .foregroundColor(.gray)
                    }
                }
                .padding()
                .background(Color(uiColor: .systemBackground).opacity(0.95))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
                .transition(.scale.combined(with: .opacity))
            } else {
                Spacer().frame(height: 60)
            }
            
            // Buttons
            if viewModel.resultColor == .green {
                // Correct -> Next
                Button(action: viewModel.nextModeOrKana) {
                    Text("Continue")
                        .font(.title3.weight(.bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 60)
                        .background(Color.green)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
                }
            } else if viewModel.resultColor == .orange || viewModel.resultColor == .red {
                // Wrong -> Try Again / Show Hint
                HStack(spacing: 16) {
                    Button(action: viewModel.clearDrawing) {
                        Text("Try Again")
                            .font(.headline.weight(.bold))
                            .foregroundColor(.indigo)
                            .frame(maxWidth: .infinity)
                            .frame(height: 60)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    
                    if !viewModel.showHint && viewModel.currentMode != .trace {
                        Button(action: viewModel.enableHint) {
                            Text("Show Hint")
                                .font(.headline.weight(.bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 60)
                                .background(Color.orange)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }
                }
            } else {
                // Default -> Clear / Check
                HStack(spacing: 16) {
                    Button(action: viewModel.clearDrawing) {
                        Image(systemName: "trash")
                            .font(.title2.weight(.bold))
                            .foregroundColor(.white)
                            .frame(width: 60, height: 60)
                            .background(Color.white.opacity(0.2))
                            .clipShape(Circle())
                    }
                    .accessibilityLabel("Clear drawing")
                    
                    Button(action: { viewModel.checkDrawing(canvasSize: canvasSize) }) {
                        HStack {
                            if viewModel.isChecking {
                                ProgressView().tint(.indigo)
                            } else {
                                Image(systemName: "checkmark")
                                    .font(.headline.weight(.bold))
                                Text("Check")
                                    .font(.title3.weight(.bold))
                            }
                        }
                        .foregroundColor(.indigo)
                        .frame(maxWidth: .infinity)
                        .frame(height: 60)
                        .background(viewModel.canCheckDrawing ? Color.white : Color.white.opacity(0.6))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .disabled(viewModel.isChecking || !viewModel.canCheckDrawing)
                }
            }
        }
        .padding(.horizontal, 24)
    }
}
