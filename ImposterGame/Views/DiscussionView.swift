import SwiftUI

struct DiscussionView: View {
    @EnvironmentObject private var viewModel: GameViewModel
    @State private var showExitConfirm = false

    private var timerProgress: Double {
        let total = max(1, viewModel.settings.roundDurationSeconds)
        return min(1.0, max(0.0, Double(viewModel.remainingSeconds) / Double(total)))
    }

    private var formattedTime: String {
        let mins = viewModel.remainingSeconds / 60
        let secs = viewModel.remainingSeconds % 60
        return String(format: "%d:%02d", mins, secs)
    }

    private var timerTint: Color {
        if viewModel.remainingSeconds == 0 {
            return AppTheme.imposterRed
        } else if viewModel.remainingSeconds <= 15 {
            return AppTheme.warmAmber
        }
        return AppTheme.primaryAccent
    }

    var body: some View {
        VStack(spacing: 18) {
            topBar

            ScrollView {
                VStack(spacing: 18) {
                    // Starting speaker + category
                    SurfaceCard {
                        HStack(spacing: 14) {
                            PlayerAvatar(
                                name: viewModel.startingPlayer?.name ?? "?",
                                tint: AppTheme.primaryAccent,
                                size: 46
                            )
                            VStack(alignment: .leading, spacing: 3) {
                                Text("FIRST TO GIVE A CLUE")
                                    .font(.caption2.weight(.bold))
                                    .tracking(1.2)
                                    .foregroundStyle(.secondary)
                                Text(viewModel.startingPlayer?.name ?? "Anyone")
                                    .font(.title3.weight(.bold))
                            }
                            Spacer()
                            if let category = viewModel.activeCategory {
                                Label(category.name, systemImage: category.symbol)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Color(hex: category.accentHex))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule().fill(Color(hex: category.accentHex).opacity(0.14))
                                    )
                            }
                        }
                    }

                    // Circular Countdown Timer
                    SurfaceCard(padding: 24) {
                        VStack(spacing: 20) {
                            ZStack {
                                Circle()
                                    .stroke(Color(.tertiarySystemGroupedBackground), lineWidth: 12)

                                Circle()
                                    .trim(from: 0, to: timerProgress)
                                    .stroke(
                                        timerTint,
                                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                                    )
                                    .rotationEffect(.degrees(-90))
                                    .animation(.easeInOut(duration: 0.35), value: timerProgress)

                                VStack(spacing: 4) {
                                    Text(formattedTime)
                                        .font(.system(size: 46, weight: .bold, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundStyle(viewModel.remainingSeconds == 0 ? AppTheme.imposterRed : .primary)

                                    Text(viewModel.remainingSeconds == 0 ? "Time's Up!" : (viewModel.isTimerRunning ? "Discussion Live" : "Paused"))
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .frame(width: 196, height: 196)

                            // Timer controls
                            HStack(spacing: 10) {
                                SecondaryActionButton(
                                    title: viewModel.isTimerRunning ? "Pause" : "Resume",
                                    icon: viewModel.isTimerRunning ? "pause.fill" : "play.fill"
                                ) {
                                    viewModel.toggleTimer()
                                }

                                SecondaryActionButton(title: "+30s", icon: "plus") {
                                    viewModel.addTimerSeconds(30)
                                }

                                SecondaryActionButton(title: "Reset", icon: "arrow.counterclockwise") {
                                    viewModel.resetTimer()
                                }
                            }
                        }
                    }

                    // Clue Prompt Card
                    SurfaceCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label("Clue Prompt", systemImage: "lightbulb.fill")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(AppTheme.warmAmber)
                                Spacer()
                                Button {
                                    viewModel.nextCluePrompt()
                                } label: {
                                    Label("Next", systemImage: "arrow.triangle.2.circlepath")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(AppTheme.primaryAccent)
                                }
                            }

                            Text(viewModel.currentCluePrompt)
                                .font(.body.weight(.medium))
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    // Active Players Summary
                    SurfaceCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Still In (\(viewModel.activePlayers.count))")
                                    .font(.subheadline.weight(.bold))
                                Spacer()
                                Text("\(viewModel.activeImposters.count) Imposter\(viewModel.activeImposters.count == 1 ? "" : "s") hidden")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(AppTheme.imposterRed)
                            }

                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                                ForEach(viewModel.activePlayers) { player in
                                    HStack(spacing: 6) {
                                        PlayerAvatar(name: player.name, tint: AppTheme.primaryAccent, size: 24)
                                        Text(player.name)
                                            .font(.caption.weight(.semibold))
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(Color(.tertiarySystemGroupedBackground))
                                    )
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 16)
            }

            PrimaryActionButton(
                title: "Start Voting",
                icon: "hand.raised.fill",
                tint: AppTheme.imposterRed
            ) {
                viewModel.beginVotingPhase()
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 8)
        }
        .padding(.top, 12)
        .confirmationDialog("End this match?", isPresented: $showExitConfirm, titleVisibility: .visible) {
            Button("Return to Setup", role: .destructive) {
                viewModel.returnToSetup()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                showExitConfirm = true
            } label: {
                Image(systemName: "xmark")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Color(.secondarySystemGroupedBackground)))
            }

            Spacer()

            Text("Round \(viewModel.roundNumber) • Discussion")
                .font(.subheadline.weight(.bold))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().fill(Color(.secondarySystemGroupedBackground)))

            Spacer()

            Color.clear.frame(width: 36, height: 36)
        }
        .padding(.horizontal, 18)
    }
}
