import SwiftUI

struct OnboardingView: View {
    @AppStorage("hasSeenOnboarding") var hasSeenOnboarding: Bool = false
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            Text("Welcome!")
                .font(.largeTitle.weight(.bold))
            
            VStack(alignment: .leading, spacing: 32) {
                onboardingRow(icon: "pencil.line", title: "Learn by writing", desc: "Practice Hiragana by writing directly on the screen.")
                onboardingRow(icon: "checkmark.seal", title: "Instant feedback", desc: "The app checks your handwriting and accepts close attempts.")
                onboardingRow(icon: "brain.head.profile", title: "Build muscle memory", desc: "Trace, copy, and recall each character until it sticks.")
            }
            .padding(.horizontal, 32)
            
            Spacer()
            
            Button(action: {
                hasSeenOnboarding = true
            }) {
                Text("Start with あいうえお")
                    .font(.headline.weight(.bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 60)
                    .background(Color.indigo)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .padding(.horizontal, 32)
            }
            .padding(.bottom, 40)
        }
    }
    
    private func onboardingRow(icon: String, title: String, desc: String) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.largeTitle)
                .foregroundColor(.indigo)
                .frame(width: 50)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(desc)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
