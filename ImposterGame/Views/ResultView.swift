import SwiftUI

struct ResultView: View {
    @EnvironmentObject private var viewModel: GameViewModel

    private var isFinalScreen: Bool {
        viewModel.phase == .gameOver
    }

    var body: some View {
        VStack(spacing: 18) {
            ScrollView {
                VStack(spacing: 18) {
                    if isFinalScreen {
                        gameOverBanner
                        secretWordRevealCard
                        impostersBreakdownCard
                        voteBreakdownCard
                    } else {
                        roundEliminationCard
                        voteBreakdownCard
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 20)
                .padding(.bottom, 16)
            }

            // Bottom Actions
            VStack(spacing: 10) {
                if isFinalScreen {
                    PrimaryActionButton(
                        title: "Play Again (Same Roster)",
                        icon: "arrow.clockwise",
                        tint: AppTheme.primaryAccent
                    ) {
                        viewModel.startNewGame()
                    }
                    SecondaryActionButton(title: "Back to Setup", icon: "slider.horizontal.3") {
                        viewModel.returnToSetup()
                    }
                } else {
                    PrimaryActionButton(
                        title: "Continue to Round \(viewModel.roundNumber + 1)",
                        icon: "arrow.right",
                        tint: AppTheme.primaryAccent
                    ) {
                        viewModel.continueToNextDiscussionRound()
                    }
                    SecondaryActionButton(title: "Reveal All & End Match", icon: "eye.fill") {
                        viewModel.revealFullGameNow()
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 10)
        }
    }

    // MARK: - Final Game Over Sections

    private var gameOverBanner: some View {
        let crewWon = viewModel.winner == .crew
        let colors: [Color] = crewWon
            ? [AppTheme.crewEmerald, Color(hex: "047857")]
            : [AppTheme.imposterRed, Color(hex: "991B1B")]

        return VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(.white.opacity(0.18))
                    .frame(width: 74, height: 74)
                Image(systemName: crewWon ? "trophy.fill" : "theatermasks.fill")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(.white)
            }

            Text(crewWon ? "Crew Wins!" : "Imposter Wins!")
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)

            Text(viewModel.winReason)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.88))
                .multilineTextAlignment(.center)

            if let elimination = viewModel.lastElimination, let player = elimination.eliminatedPlayer {
                Text("\(player.name) was voted out (\(elimination.wasImposter ? "Imposter" : "Crew")).")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(.white.opacity(0.2)))
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 20)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .shadow(color: (crewWon ? AppTheme.crewEmerald : AppTheme.imposterRed).opacity(0.32),
                        radius: 16, x: 0, y: 8)
        )
    }

    private var secretWordRevealCard: some View {
        SurfaceCard {
            VStack(spacing: 8) {
                Text("THE SECRET WORD WAS")
                    .font(.caption.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(.secondary)

                Text(viewModel.activeWord?.word ?? "—")
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .foregroundStyle(AppTheme.primaryAccent)
                    .multilineTextAlignment(.center)

                if let category = viewModel.activeCategory {
                    Label(category.name, systemImage: category.symbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(hex: category.accentHex))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color(hex: category.accentHex).opacity(0.14)))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
    }

    private var impostersBreakdownCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 12) {
                Label(
                    viewModel.allImposters.count == 1 ? "The Imposter" : "The Imposters",
                    systemImage: "theatermasks.fill"
                )
                .font(.headline)
                .foregroundStyle(AppTheme.imposterRed)

                ForEach(viewModel.allImposters) { imposter in
                    HStack(spacing: 12) {
                        PlayerAvatar(name: imposter.name, tint: AppTheme.imposterRed, size: 38)
                        Text(imposter.name)
                            .font(.body.weight(.semibold))
                        Spacer()
                        Text(imposter.isEliminated ? "Caught" : "Escaped")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(imposter.isEliminated ? AppTheme.crewEmerald : AppTheme.imposterRed)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                Capsule().fill(
                                    (imposter.isEliminated ? AppTheme.crewEmerald : AppTheme.imposterRed).opacity(0.14)
                                )
                            )
                    }
                }
            }
        }
    }

    // MARK: - Mid-Game Round Elimination

    private var roundEliminationCard: some View {
        let elimination = viewModel.lastElimination
        let wasSkipped = elimination?.wasTieOrSkipped ?? true
        let wasImposter = elimination?.wasImposter ?? false
        let tint: Color = wasSkipped ? AppTheme.warmAmber : (wasImposter ? AppTheme.crewEmerald : AppTheme.imposterRed)

        return SurfaceCard(padding: 24) {
            VStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(tint.opacity(0.16))
                        .frame(width: 72, height: 72)
                    Image(systemName: wasSkipped ? "equal.circle.fill" : (wasImposter ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"))
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(tint)
                }

                if wasSkipped {
                    Text("No One Eliminated")
                        .font(.title.weight(.bold))
                    Text("The vote was tied or skipped. The game continues.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else if let player = elimination?.eliminatedPlayer {
                    Text("\(player.name) Eliminated")
                        .font(.title.weight(.bold))
                    Text(wasImposter ? "\(player.name) WAS an Imposter!" : "\(player.name) was NOT an Imposter.")
                        .font(.headline)
                        .foregroundStyle(tint)
                }

                Divider()

                HStack(spacing: 20) {
                    statBlock(value: "\(viewModel.activePlayers.count)", label: "Players Left")
                    statBlock(value: "\(viewModel.activeImposters.count)", label: "Imposters Left")
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private var voteBreakdownCard: some View {
        if let counts = viewModel.lastElimination?.voteCounts, !counts.isEmpty {
            let sorted = counts.sorted { $0.value > $1.value }
            SurfaceCard {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Vote Tally", systemImage: "chart.bar.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.secondary)

                    ForEach(sorted, id: \.key) { playerID, votes in
                        if let player = viewModel.players.first(where: { $0.id == playerID }) {
                            HStack {
                                Text(player.name)
                                    .font(.subheadline.weight(.medium))
                                Spacer()
                                Text("\(votes) vote\(votes == 1 ? "" : "s")")
                                    .font(.subheadline.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
    }

    private func statBlock(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title2.weight(.bold))
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
