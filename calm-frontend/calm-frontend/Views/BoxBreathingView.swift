import SwiftUI

/// Box breathing: Inhale 4s → Hold 4s → Exhale 4s → Hold 4s
struct BoxBreathingView: View {
    @State private var phase: BreathPhase = .inhale
    @State private var scale: CGFloat = 0.4
    @State private var timeRemaining: Int = 4
    @State private var timer: Timer?

    var onDismiss: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.85).ignoresSafeArea()

            VStack(spacing: 40) {
                Text("Box Breathing")
                    .font(.title2).fontWeight(.semibold)
                    .foregroundColor(.white)

                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.15), lineWidth: 2)
                        .frame(width: 200, height: 200)

                    Circle()
                        .fill(phase.color.opacity(0.3))
                        .frame(width: 200, height: 200)
                        .scaleEffect(scale)
                        .animation(.easeInOut(duration: 4), value: scale)

                    VStack(spacing: 4) {
                        Text(phase.label)
                            .font(.headline)
                            .foregroundColor(.white)
                        Text("\(timeRemaining)")
                            .font(.system(size: 36, weight: .thin, design: .rounded))
                            .foregroundColor(.white)
                    }
                }

                Text(phase.instruction)
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)

                Button("I'm feeling better") {
                    stopTimer()
                    onDismiss()
                }
                .foregroundColor(.white.opacity(0.5))
                .padding(.top, 20)
            }
        }
        .onAppear { startCycle() }
        .onDisappear { stopTimer() }
    }

    // MARK: - Cycle Logic

    private func startCycle() {
        phase = .inhale
        scale = 1.0
        startPhaseTimer()
    }

    private func startPhaseTimer() {
        timeRemaining = 4
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if timeRemaining > 1 {
                timeRemaining -= 1
            } else {
                advancePhase()
            }
        }
    }

    private func advancePhase() {
        phase = phase.next
        scale = (phase == .inhale || phase == .holdAfterInhale) ? 1.0 : 0.4
        startPhaseTimer()
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}

// MARK: - Supporting Types

private enum BreathPhase {
    case inhale, holdAfterInhale, exhale, holdAfterExhale

    var next: BreathPhase {
        switch self {
        case .inhale: return .holdAfterInhale
        case .holdAfterInhale: return .exhale
        case .exhale: return .holdAfterExhale
        case .holdAfterExhale: return .inhale
        }
    }

    var label: String {
        switch self {
        case .inhale: return "Inhale"
        case .holdAfterInhale: return "Hold"
        case .exhale: return "Exhale"
        case .holdAfterExhale: return "Hold"
        }
    }

    var instruction: String {
        switch self {
        case .inhale: return "Breathe in slowly through your nose"
        case .holdAfterInhale: return "Hold gently"
        case .exhale: return "Breathe out slowly through your mouth"
        case .holdAfterExhale: return "Hold gently before the next breath"
        }
    }

    var color: Color {
        switch self {
        case .inhale, .holdAfterInhale: return .blue
        case .exhale, .holdAfterExhale: return .teal
        }
    }
}
