import SwiftUI

/// 5-4-3-2-1 sensory grounding technique.
struct GroundingView: View {
    @State private var currentStep = 0
    @State private var timer: Timer?
    @State private var inputText = ""
    @FocusState private var inputFocused: Bool

    var onDismiss: () -> Void

    private let steps: [GroundingStep] = [
        GroundingStep(count: 5, sense: "See", prompt: "Find 5 things you can see right now.", icon: "👁️"),
        GroundingStep(count: 4, sense: "Hear", prompt: "Notice 4 sounds you can hear.", icon: "👂"),
        GroundingStep(count: 3, sense: "Touch", prompt: "Feel 3 things you can physically touch.", icon: "🤲"),
        GroundingStep(count: 2, sense: "Smell", prompt: "Find 2 things you can smell.", icon: "👃"),
        GroundingStep(count: 1, sense: "Taste", prompt: "Notice 1 thing you can taste.", icon: "👅"),
    ]

    var body: some View {
        ZStack {
            Color.black.opacity(0.9).ignoresSafeArea()

            VStack(spacing: 0) {
                // Progress dots
                HStack(spacing: 8) {
                    ForEach(0..<steps.count, id: \.self) { i in
                        Circle()
                            .fill(i <= currentStep ? Color.white : Color.white.opacity(0.2))
                            .frame(width: 8, height: 8)
                    }
                }
                .padding(.top, 60)

                Spacer()

                // Step content
                let step = steps[currentStep]
                VStack(spacing: 24) {
                    Text(step.icon)
                        .font(.system(size: 64))

                    Text("\(step.count)")
                        .font(.system(size: 80, weight: .ultraLight, design: .rounded))
                        .foregroundColor(.white)

                    Text("things to \(step.sense.lowercased())")
                        .font(.title3).fontWeight(.medium)
                        .foregroundColor(.white.opacity(0.8))

                    Text(step.prompt)
                        .font(.body)
                        .foregroundColor(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)

                    TextField("Type what you notice…", text: $inputText)
                        .focused($inputFocused)
                        .font(.body)
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 20)
                        .background(Color.white.opacity(0.08))
                        .cornerRadius(12)
                        .padding(.horizontal, 40)
                }

                Spacer()

                // Navigation
                HStack(spacing: 20) {
                    if currentStep > 0 {
                        Button(action: previousStep) {
                            Image(systemName: "chevron.left")
                                .foregroundColor(.white.opacity(0.5))
                                .font(.title2)
                        }
                    }

                    Spacer()

                    if currentStep < steps.count - 1 {
                        Button(action: nextStep) {
                            HStack {
                                Text("Next")
                                Image(systemName: "chevron.right")
                            }
                            .foregroundColor(.white)
                            .font(.headline)
                        }
                    } else {
                        Button("Done — I'm grounded") {
                            stopTimer()
                            onDismiss()
                        }
                        .foregroundColor(.white)
                        .font(.headline)
                    }
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 60)
            }
        }
        .onDisappear { stopTimer() }
    }

    // MARK: - Navigation

    private func nextStep() {
        guard currentStep < steps.count - 1 else { return }
        inputText = ""
        withAnimation(.easeInOut) { currentStep += 1 }
        resetTimer()
    }

    private func previousStep() {
        guard currentStep > 0 else { return }
        inputText = ""
        withAnimation(.easeInOut) { currentStep -= 1 }
        resetTimer()
    }

    private func startAutoAdvance() {
        timer = Timer.scheduledTimer(withTimeInterval: 20, repeats: false) { _ in
            nextStep()
        }
    }

    private func resetTimer() {
        stopTimer()
        startAutoAdvance()
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}

private struct GroundingStep {
    let count: Int
    let sense: String
    let prompt: String
    let icon: String
}
