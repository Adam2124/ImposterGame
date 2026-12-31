import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var viewModel: GameViewModel
    @State private var showPreferences = false

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            Group {
                switch viewModel.phase {
                case .setup:
                    SetupView(showPreferences: $showPreferences)
                        .transition(.opacity.combined(with: .move(edge: .leading)))
                case .reveal:
                    RevealView()
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                removal: .move(edge: .leading).combined(with: .opacity)))
                case .discussion:
                    DiscussionView()
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                removal: .move(edge: .leading).combined(with: .opacity)))
                case .voting:
                    VotingView()
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                removal: .move(edge: .leading).combined(with: .opacity)))
                case .roundOutcome, .gameOver:
                    ResultView()
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }
            .animation(.spring(response: 0.42, dampingFraction: 0.86), value: viewModel.phase)
        }
        .sheet(isPresented: $showPreferences) {
            PreferencesSheet()
                .environmentObject(viewModel)
        }
    }
}

private struct PreferencesSheet: View {
    @EnvironmentObject private var viewModel: GameViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Feedback") {
                    Toggle(isOn: $viewModel.settings.soundEnabled) {
                        Label("Sound Effects", systemImage: "speaker.wave.2.fill")
                    }
                    Toggle(isOn: $viewModel.settings.hapticsEnabled) {
                        Label("Haptic Feedback", systemImage: "iphone.radiowaves.left.and.right")
                    }
                }

                Section("Appearance") {
                    Picker("Theme", selection: $viewModel.settings.appearance) {
                        ForEach(AppearancePreference.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("How to Play") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("1. Pass the phone so every player secretly views their role.")
                        Text("2. Crew members share the same secret word; Imposters do not.")
                        Text("3. Take turns giving short clues without giving away the word.")
                        Text("4. Discuss and vote out the suspected Imposter before they blend in.")
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Preferences")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
