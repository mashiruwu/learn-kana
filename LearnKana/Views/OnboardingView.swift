import SwiftUI

private typealias D = LingraphDesign

/// Three short steps, one idea each, ending inside the app with the first lesson open.
struct OnboardingView: View {
    let onFinish: () -> Void
    @State private var page = 0
    @AppStorage(Settings.preferredScript) private var preferredRaw = KanaScript.hiragana.rawValue
    @AppStorage(Settings.newPerDay) private var newPerDay = 5
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let pageCount = 3

    var body: some View {
        VStack(spacing: D.Spacing.large) {
            HStack(spacing: D.Spacing.medium) {
                if page > 0 {
                    IconButton(systemImage: "chevron.left", label: "Back") { withAnimation(D.Motion.standard(reduceMotion)) { page -= 1 } }
                } else {
                    Color.clear.frame(width: D.Spacing.minimumTapTarget, height: D.Spacing.minimumTapTarget)
                }
                ProgressBar(value: Double(page + 1) / Double(pageCount), height: 8)
                    .accessibilityElement().accessibilityLabel(Text("Step \(page + 1) of \(pageCount)"))
                Button("Skip", action: onFinish).buttonStyle(PlainActionStyle()).opacity(page == pageCount - 1 ? 0 : 1)
                    .disabled(page == pageCount - 1)
            }
            .padding(.top, D.Spacing.small)

            ScrollView {
                Group {
                    switch page {
                    case 0: welcome
                    case 1: scriptChoice
                    default: paceChoice
                    }
                }
                .id(page)
                .transition(.opacity.combined(with: .offset(x: 24)))
            }
            .scrollBounceBehavior(.basedOnSize)

            Button(page == pageCount - 1 ? "Start my first lesson" : "Continue") {
                if page == pageCount - 1 { onFinish() } else { withAnimation(D.Motion.standard(reduceMotion)) { page += 1 } }
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.bottom, D.Spacing.small)
        }
        .padding(.horizontal, D.Spacing.screenHorizontal)
        .readableColumn()
        .background(D.Colors.background.ignoresSafeArea())
    }

    private var welcome: some View {
        VStack(spacing: D.Spacing.xLarge) {
            TodayArtwork(glyphs: ["あ", "ア", "ね"]).frame(height: 230)
                .clipShape(RoundedRectangle(cornerRadius: D.Radius.largeTile, style: .continuous))
                .padding(.top, D.Spacing.small)
            VStack(spacing: D.Spacing.small) {
                Text("Hi, I'm Nori!").font(D.Typography.largeTitle).foregroundStyle(D.Colors.label)
                Text("Let's learn to read, hear and write Japanese kana — a few minutes a day.")
                    .font(D.Typography.body).foregroundStyle(D.Colors.labelSecondary)
            }
            .multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: D.Spacing.medium) {
                feature("pencil.tip", "Write with your finger", "Your handwriting is checked right on your phone.")
                feature("speaker.wave.2.fill", "Hear every kana", "Native Japanese pronunciation, even offline.")
                feature("arrow.triangle.2.circlepath", "Remember for good", "Spaced reviews bring kana back right before you'd forget.")
            }
            .surfaceCard()
        }
    }

    private func feature(_ icon: String, _ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: D.Spacing.medium) {
            Image(systemName: icon).font(.headline).foregroundStyle(D.Colors.primary)
                .frame(width: 36, height: 36).background(D.Colors.iconTint, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(D.Typography.headline).foregroundStyle(D.Colors.label)
                Text(detail).font(D.Typography.subheadline).foregroundStyle(D.Colors.labelSecondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var scriptChoice: some View {
        VStack(alignment: .leading, spacing: D.Spacing.large) {
            title("Where do you want to start?", "You can switch any time in Settings.")
            option(selected: preferredRaw == KanaScript.hiragana.rawValue, glyph: "あ", tint: D.Illustration.sakura,
                   title: "Hiragana from zero", detail: "The first script every learner needs.") { preferredRaw = KanaScript.hiragana.rawValue }
            option(selected: preferredRaw == KanaScript.katakana.rawValue, glyph: "ア", tint: D.Illustration.mint,
                   title: "Katakana", detail: "I already know hiragana.") { preferredRaw = KanaScript.katakana.rawValue }
        }
        .padding(.top, D.Spacing.section)
    }

    private var paceChoice: some View {
        VStack(alignment: .leading, spacing: D.Spacing.large) {
            title("Pick a daily pace", "Reviews are added on top, and they get lighter over time.")
            option(selected: newPerDay == 3, glyph: "3", tint: D.Illustration.mint, title: "Relaxed", detail: "3 new kana a day · about 3 min") { newPerDay = 3 }
            option(selected: newPerDay == 5, glyph: "5", tint: D.Illustration.lavender, title: "Steady", detail: "5 new kana a day · about 5 min") { newPerDay = 5 }
            option(selected: newPerDay == 8, glyph: "8", tint: D.Illustration.sakura, title: "Fast", detail: "8 new kana a day · about 8 min") { newPerDay = 8 }
        }
        .padding(.top, D.Spacing.section)
    }

    private func title(_ text: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: D.Spacing.small) {
            Text(text).font(D.Typography.screenTitle).foregroundStyle(D.Colors.label).accessibilityAddTraits(.isHeader)
            Text(detail).font(D.Typography.subheadline).foregroundStyle(D.Colors.labelSecondary)
        }
    }

    private func option(selected: Bool, glyph: String, tint: Color, title: LocalizedStringKey, detail: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: D.Spacing.medium) {
                Text(verbatim: glyph).font(.title.weight(.bold)).foregroundStyle(D.Colors.label)
                    .frame(width: 56, height: 56).background(tint, in: RoundedRectangle(cornerRadius: D.Radius.tile, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(D.Typography.headline).foregroundStyle(D.Colors.label)
                    Text(detail).font(D.Typography.subheadline).foregroundStyle(D.Colors.labelSecondary)
                }
                Spacer(minLength: 0)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title2).foregroundStyle(selected ? D.Colors.primary : D.Colors.fillStrong)
            }
            .padding(D.Spacing.medium)
            .background(selected ? D.Colors.selectedFill : D.Colors.surface, in: RoundedRectangle(cornerRadius: D.Radius.card, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: D.Radius.card, style: .continuous)
                .stroke(selected ? D.Colors.primary : D.Colors.separator, lineWidth: selected ? D.Border.selected : D.Border.regular))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }
}
