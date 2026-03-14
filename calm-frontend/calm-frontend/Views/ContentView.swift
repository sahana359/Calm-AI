import SwiftUI

struct ContentView: View {
    @StateObject private var socket = BackendSocketService()
    @State private var audioCapture = AudioCaptureService()
    @State private var isListening = false
    @State private var showIntervention = false
    @State private var manualExercise: InterventionType? = nil
    @State private var lockedIntervention: InterventionType? = nil
    @State private var pulseScale: CGFloat = 1.0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                Text("🌿 Calm")
                    .font(.system(size: 34, weight: .thin, design: .rounded))
                    .foregroundColor(.white)
                    .tracking(6)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 64)

                Spacer()

                // Voice button
                VStack(spacing: 14) {
                    ZStack {
                        if isListening {
                            Circle()
                                .fill(Color.white.opacity(0.07))
                                .frame(width: 148, height: 148)
                                .scaleEffect(pulseScale)
                                .animation(
                                    .easeInOut(duration: 1.8).repeatForever(autoreverses: true),
                                    value: pulseScale
                                )
                        }

                        Circle()
                            .fill(isListening ? Color.white.opacity(0.13) : Color.white.opacity(0.06))
                            .frame(width: 92, height: 92)

                        Image(systemName: isListening ? "mic.fill" : "mic")
                            .font(.system(size: 30))
                            .foregroundColor(isListening ? .white : .white.opacity(0.45))
                    }
                    .onTapGesture { toggleListening() }

                    Text(listeningLabel)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.35))

                    if isListening && socket.anxietyScore > 0 {
                        Text("Anxiety signal: \(Int(socket.anxietyScore * 100))%")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.25))
                    }
                }

                Spacer()

                // Exercise cards
                VStack(spacing: 10) {
                    Text("EXERCISES")
                        .font(.caption2).fontWeight(.semibold)
                        .foregroundColor(.white.opacity(0.25))
                        .kerning(1.5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 28)

                    HStack(spacing: 12) {
                        ExerciseCard(
                            title: "Box Breathing",
                            subtitle: "4 · 4 · 4 · 4",
                            icon: "wind",
                            color: .blue
                        ) {
                            manualExercise = .boxBreathing
                            withAnimation(.easeInOut(duration: 0.4)) { showIntervention = true }
                        }

                        ExerciseCard(
                            title: "Grounding",
                            subtitle: "5 · 4 · 3 · 2 · 1",
                            icon: "leaf",
                            color: .purple
                        ) {
                            manualExercise = .grounding54321
                            withAnimation(.easeInOut(duration: 0.4)) { showIntervention = true }
                        }
                    }
                    .padding(.horizontal, 24)
                }
                .padding(.bottom, 52)
            }

            // Intervention overlay
            if showIntervention {
                interventionView
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .onAppear { pulseScale = 1.2 }
        .onChange(of: socket.currentIntervention) { intervention in
            if intervention != .none && !showIntervention {
                lockedIntervention = intervention
                audioCapture.stop()
                withAnimation(.easeInOut(duration: 0.4)) { showIntervention = true }
            }
        }
    }

    // MARK: - Computed

    private var listeningLabel: String {
        guard isListening else { return "Tap to listen" }
        return socket.isConnected ? "Listening…" : "Connecting…"
    }

    private var activeIntervention: InterventionType {
        manualExercise ?? lockedIntervention ?? socket.currentIntervention
    }

    @ViewBuilder
    private var interventionView: some View {
        switch activeIntervention {
        case .boxBreathing:
            BoxBreathingView { dismissIntervention() }
        case .grounding54321:
            GroundingView { dismissIntervention() }
        case .none:
            EmptyView()
        }
    }

    // MARK: - Actions

    private func toggleListening() {
        if isListening {
            stopListening()
        } else {
            startListening()
        }
    }

    private func startListening() {
        isListening = true
        socket.connect()
        audioCapture.onChunk = { [weak socket] data in
            socket?.sendAudioChunk(data)
        }
        try? audioCapture.start()
    }

    private func stopListening() {
        isListening = false
        audioCapture.stop()
        socket.disconnect()
    }

    private func dismissIntervention() {
        withAnimation(.easeInOut(duration: 0.4)) {
            showIntervention = false
            manualExercise = nil
            lockedIntervention = nil
        }
        if isListening {
            try? audioCapture.start()
        }
    }
}

// MARK: - Exercise Card

private struct ExerciseCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)

                Spacer()

                Text(title)
                    .font(.subheadline).fontWeight(.medium)
                    .foregroundColor(.white)
                    .padding(.bottom, 4)

                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.35))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .frame(height: 116)
            .background(Color.white.opacity(0.07))
            .cornerRadius(18)
        }
    }
}
