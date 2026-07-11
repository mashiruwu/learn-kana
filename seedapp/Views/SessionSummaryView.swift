import SwiftUI

struct SessionSummaryView: View {
    let improved: [String]
    let needsReview: [String]
    let onPracticeAgain: () -> Void
    let onDone: () -> Void
    
    var body: some View {
        VStack(spacing: 32) {
            Text("Session Complete")
                .font(.largeTitle.weight(.bold))
                .foregroundColor(.white)
            
            VStack(spacing: 16) {
                summaryRow(title: "Characters practiced", count: improved.count + needsReview.count)
                summaryRow(title: "Correct", count: improved.count)
                summaryRow(title: "Needs review", count: needsReview.count)
            }
            .padding()
            .background(Color.white.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            
            if !improved.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("You improved:")
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.8))
                    Text(improved.joined(separator: "  "))
                        .font(.title)
                        .foregroundColor(.green)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            if !needsReview.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Needs review:")
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.8))
                    Text(needsReview.joined(separator: "  "))
                        .font(.title)
                        .foregroundColor(.orange)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            
            Spacer()
            
            HStack(spacing: 16) {
                Button(action: onPracticeAgain) {
                    Text("Practice Again")
                        .font(.headline.weight(.bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 60)
                        .background(Color.indigo)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                
                Button(action: onDone) {
                    Text("Back Home")
                        .font(.headline.weight(.bold))
                        .foregroundColor(.indigo)
                        .frame(maxWidth: .infinity)
                        .frame(height: 60)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
        .padding(32)
    }
    
    private func summaryRow(title: String, count: Int) -> some View {
        HStack {
            Text(title)
                .foregroundColor(.white)
            Spacer()
            Text("\(count)")
                .fontWeight(.bold)
                .foregroundColor(.white)
        }
    }
}
