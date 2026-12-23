import PencilKit
import SwiftUI

private typealias D = LingraphDesign

/// Handwriting check state for one write step.
@MainActor
@Observable
final class WriteModel {
    enum Status: Equatable {
        case idle
        case checking
        case correct
        case wrong(looksLike: String?)
        case guide(title: String, message: String)
    }

    var drawing = PKDrawing()
    private(set) var status: Status = .idle
    private(set) var attempts = 0
    var showHint = false
    private(set) var strokeTip: String?

    var hasInk: Bool { !drawing.strokes.isEmpty }
    var strokeCount: Int { drawing.strokes.count }

    func clear() {
        drawing = PKDrawing()
        strokeTip = nil
        if status != .checking, !isCorrect { status = .idle }
    }

    func undo() {
        guard !drawing.strokes.isEmpty, status != .checking, !isCorrect else { return }
        drawing = PKDrawing(strokes: drawing.strokes.dropLast())
    }

    /// Any change to the ink answers the last message, so it goes back to a neutral state.
    func inkChanged() {
        if needsRetry { status = .idle; strokeTip = nil }
    }

    var isCorrect: Bool { status == .correct }

    /// The last check asked for another try.
    var needsRetry: Bool {
        switch status {
        case .wrong, .guide: true
        default: false
        }
    }

    func check(kana: KanaCharacter, canvasSize: CGSize, strictness: String, completion: @escaping (Bool) -> Void) {
        guard canvasSize.width > 0, hasInk, status != .checking else { return }
        if let issue = DrawingGuideAnalyzer.evaluate(drawing: drawing, canvasSize: canvasSize, strictness: strictness) {
            status = .guide(title: issue.title, message: issue.message)
            Haptics.play(.warning)
            return
        }
        strokeTip = StrokeOrder.issue(drawing: drawing, reference: StrokeOrder.reference(for: kana.kana))
        if strictness == "Normal", let strokeTip {
            status = .guide(title: String(localized: "Check the stroke order."), message: strokeTip)
            Haptics.play(.warning)
            return
        }
        status = .checking
        attempts += 1
        let strokes = StrokeOrder.points(of: drawing)
        let lenient = strictness != "Normal"
        Task { [weak self] in
            let outcome = await Task.detached(priority: .userInitiated) {
                StrokeOrder.matcher.evaluate(strokes, target: kana.kana, lenient: lenient)
            }.value
            guard let self, self.status == .checking else { return }
            self.status = outcome.isMatch ? .correct : .wrong(looksLike: outcome.closest == kana.kana ? nil : outcome.closest)
            Haptics.play(outcome.isMatch ? .success : .error)
            completion(outcome.isMatch)
        }
    }
}

struct WriteStepView: View {
    let kana: KanaCharacter
    let trace: Bool
    let onResult: (_ correct: Bool, _ usedHint: Bool) -> Void
    let onSkip: () -> Void
    let onContinue: () -> Void

    @State private var model = WriteModel()
    @State private var canvasSize: CGSize = .zero
    @AppStorage(Settings.guideLines) private var guideLines = true
    @AppStorage(Settings.strictness) private var strictness = "Easy"
    @AppStorage(Settings.showRomajiHints) private var showRomaji = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: D.Spacing.large) {
            prompt
            canvas
            feedback
            Spacer(minLength: 0)
            controls
        }
        .onChange(of: kana) { model = WriteModel() }
        .onChange(of: model.drawing) { model.inkChanged() }
    }

    private var prompt: some View {
        VStack(spacing: D.Spacing.xSmall) {
            Text(trace ? "Trace it" : "Write it from memory")
                .font(D.Typography.sectionCaption).textCase(.uppercase).foregroundStyle(D.Colors.labelSecondary)
            HStack(spacing: D.Spacing.small) {
                Text(verbatim: trace ? kana.kana : kana.romaji)
                    .font(D.Typography.question).foregroundStyle(D.Colors.label)
                Button { Speech.shared.speak(kana) } label: {
                    Image(systemName: "speaker.wave.2.fill").font(.body.weight(.bold))
                        .frame(width: D.Spacing.minimumTapTarget, height: D.Spacing.minimumTapTarget)
                }
                .buttonStyle(.plain).foregroundStyle(D.Colors.primary)
                .accessibilityLabel(Text("Play sound"))
            }
            let count = StrokeOrder.reference(for: kana.kana).count
            if count > 0 {
                Text("\(count) strokes").font(D.Typography.footnote).foregroundStyle(D.Colors.labelTertiary)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var canvas: some View {
        GeometryReader { geo in
            ZStack {
                RoundedRectangle(cornerRadius: D.Radius.largeTile, style: .continuous).fill(D.Colors.paper)
                if guideLines { guides(in: geo.size) }
                if trace || model.showHint {
                    let order = StrokeOrder.reference(for: kana.kana)
                    if order.isEmpty {
                        Text(verbatim: kana.kana)
                            .font(.system(size: min(geo.size.width, geo.size.height) * 0.62, weight: .regular))
                            .foregroundStyle(D.Colors.labelTertiary.opacity(0.28))
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    } else {
                        StrokeOrderGuide(strokes: order, rect: DrawingGuideAnalyzer.guideRect(in: geo.size))
                            .id(kana.id)
                    }
                }
                DrawingCanvasView(drawing: $model.drawing)
                    .clipShape(RoundedRectangle(cornerRadius: D.Radius.largeTile, style: .continuous))
                if model.status == .checking {
                    RoundedRectangle(cornerRadius: D.Radius.largeTile, style: .continuous).fill(D.Colors.surface.opacity(0.6))
                    VStack(spacing: D.Spacing.small) {
                        NoriMascot(mood: .thinking).frame(width: 80, height: 80)
                        Text("Reading your writing…").font(D.Typography.footnote.weight(.semibold)).foregroundStyle(D.Colors.labelSecondary)
                    }
                    .allowsHitTesting(false)
                }
            }
            .overlay(RoundedRectangle(cornerRadius: D.Radius.largeTile, style: .continuous)
                .stroke(borderColor, lineWidth: model.isCorrect ? D.Border.selected : D.Border.regular))
            .onAppear { canvasSize = geo.size }
            .onChange(of: geo.size) { _, size in canvasSize = size }
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 420, maxHeight: 420)
        .reaction(trigger: model.attempts, correct: model.isCorrect)
    }

    private var borderColor: Color {
        switch model.status {
        case .correct: D.Colors.success
        case .wrong: D.Colors.warning
        default: D.Colors.separator
        }
    }

    private func guides(in size: CGSize) -> some View {
        Path { path in
            let rect = DrawingGuideAnalyzer.guideRect(in: size)
            path.addRoundedRect(in: rect, cornerSize: CGSize(width: 18, height: 18))
            path.move(to: CGPoint(x: size.width / 2, y: rect.minY))
            path.addLine(to: CGPoint(x: size.width / 2, y: rect.maxY))
            path.move(to: CGPoint(x: rect.minX, y: size.height / 2))
            path.addLine(to: CGPoint(x: rect.maxX, y: size.height / 2))
        }
        .stroke(D.Colors.fillStrong, style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    @ViewBuilder private var feedback: some View {
        Group {
            switch model.status {
            case .idle, .checking:
                Text(trace ? "Follow the faint shape. Big and centered works best." : "Take your time. Big and centered works best.")
                    .foregroundStyle(D.Colors.labelSecondary)
            case .correct:
                VStack(spacing: 2) {
                    Label("Nice writing!", systemImage: "checkmark.circle.fill").foregroundStyle(D.Colors.success)
                    if let tip = model.strokeTip { Text(tip).foregroundStyle(D.Colors.labelSecondary) }
                }
            case .wrong(let looksLike):
                VStack(spacing: 2) {
                    if let looksLike {
                        Text("That looked like \(looksLike).").foregroundStyle(D.Colors.warning)
                    } else {
                        Text("Almost — not quite readable yet.").foregroundStyle(D.Colors.warning)
                    }
                    if let tip = model.strokeTip {
                        Text(tip).foregroundStyle(D.Colors.labelSecondary)
                    } else {
                        Text("Try again, a little slower.").foregroundStyle(D.Colors.labelSecondary)
                    }
                }
            case .guide(let title, let message):
                VStack(spacing: 2) {
                    Text(title).foregroundStyle(D.Colors.warning)
                    Text(message).foregroundStyle(D.Colors.labelSecondary)
                }
            }
        }
        .font(D.Typography.subheadline.weight(.semibold))
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, minHeight: 44)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }

    @ViewBuilder private var controls: some View {
        if model.isCorrect {
            Button("Continue", action: onContinue).buttonStyle(PrimaryButtonStyle(tint: D.Colors.success))
        } else {
            VStack(spacing: D.Spacing.small) {
                HStack(spacing: D.Spacing.medium) {
                    IconButton(systemImage: "arrow.uturn.backward", label: "Undo last stroke") { model.undo() }
                        .disabled(!model.hasInk || model.status == .checking)
                        .opacity(model.hasInk ? 1 : 0.4)
                    IconButton(systemImage: "trash", label: "Clear drawing") { model.clear() }
                        .disabled(!model.hasInk || model.status == .checking)
                        .opacity(model.hasInk ? 1 : 0.4)
                    Button {
                        if model.needsRetry { model.clear(); return }
                        model.check(kana: kana, canvasSize: canvasSize, strictness: strictness) { correct in
                            onResult(correct, model.showHint)
                        }
                    } label: {
                        Text(model.needsRetry ? "Try again" : "Check")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(!model.hasInk || model.status == .checking)
                }
                HStack {
                    if !trace && !model.showHint && model.attempts > 0 {
                        Button("Show hint") { model.showHint = true }.buttonStyle(PlainActionStyle())
                    }
                    Spacer()
                    Button("Can't write now", action: onSkip).buttonStyle(PlainActionStyle())
                        .foregroundStyle(D.Colors.labelSecondary)
                }
            }
        }
    }
}
