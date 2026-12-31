import SwiftUI

struct RevealView: View {
    @EnvironmentObject private var viewModel: GameViewModel
    @State private var hasViewedCurrentCard = false
    @State private var showExitConfirm = false

    var body: some View {
        VStack(spacing: 20) {
            topBar

            Spacer(minLength: 8)

            if let player = viewModel.currentRevealPlayer {
                VStack(spacing: 6) {
                    Text("PASS DEVICE TO")
                        .font(.caption.weight(.bold))
                        .tracking(1.6)
                        .foregroundStyle(.secondary)
                    Text(player.name)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.center)
                }
                .id(player.id)
                .transition(.opacity.combined(with: .scale(scale: 0.94)))

                // Interactive Flip Card
                ZStack {
                    cardBack(for: player)
                        .opacity(viewModel.isCardRevealed ? 0 : 1)
                        .rotation3DEffect(
                            .degrees(viewModel.isCardRevealed ? 180 : 0),
                            axis: (x: 0, y: 1, z: 0),
                            perspective: 0.65
                        )

                    cardFront(for: player)
                        .opacity(viewModel.isCardRevealed ? 1 : 0)
                        .rotation3DEffect(
                            .degrees(viewModel.isCardRevealed ? 0 : -180),
                            axis: (x: 0, y: 1, z: 0),
                            perspective: 0.65
                        )
                }
                .frame(maxWidth: .infinity)
                .frame(height: 330)
                .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .onTapGesture {
                    viewModel.toggleRevealCard()
                    if viewModel.isCardRevealed {
                        hasViewedCurrentCard = true
                    }
                }
                .padding(.horizontal, 6)
            }

            Spacer(minLength: 8)

            // Bottom Action
            VStack(spacing: 10) {
                if viewModel.isCardRevealed {
                    PrimaryActionButton(
                        title: isLastPlayer ? "Hide & Start Discussion" : "Hide & Pass to Next Player",
                        icon: isLastPlayer ? "bubble.left.and.bubble.right.fill" : "arrow.right",
                        tint: AppTheme.primaryAccent
                    ) {
                        hasViewedCurrentCard = false
                        viewModel.advanceRevealToNextPlayer()
                    }
                } else if hasViewedCurrentCard {
                    PrimaryActionButton(
                        title: isLastPlayer ? "Start Discussion" : "Pass to Next Player",
                        icon: isLastPlayer ? "bubble.left.and.bubble.right.fill" : "arrow.right",
                        tint: AppTheme.primaryAccent
                    ) {
                        hasViewedCurrentCard = false
                        viewModel.advanceRevealToNextPlayer()
                    }
                } else {
                    Text("Make sure no one else is peeking, then tap the card.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 16)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .confirmationDialog("Leave this match?", isPresented: $showExitConfirm, titleVisibility: .visible) {
            Button("Return to Setup", role: .destructive) {
                viewModel.returnToSetup()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var isLastPlayer: Bool {
        viewModel.revealIndex + 1 >= viewModel.players.count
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

            // Progress capsule
            HStack(spacing: 6) {
                Text("Player \(viewModel.revealIndex + 1) of \(viewModel.players.count)")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color(.secondarySystemGroupedBackground)))

            Spacer()

            // Balance spacing
            Color.clear.frame(width: 36, height: 36)
        }
    }

    // MARK: - Card Faces

    private func cardBack(for player: Player) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [AppTheme.primaryAccent, Color(hex: "4338CA")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: AppTheme.primaryAccent.opacity(0.32), radius: 18, x: 0, y: 10)

            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(.white.opacity(0.16))
                        .frame(width: 82, height: 82)
                    Image(systemName: "eye.slash.fill")
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(spacing: 6) {
                    Text("Tap to Reveal")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                    Text("Private role card for \(player.name)")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                }
            }
            .padding(24)
        }
    }

    private func cardFront(for player: Player) -> some View {
        let imposter = viewModel.isImposter(player)
        let gradientColors: [Color] = imposter
            ? [AppTheme.imposterRed, Color(hex: "991B1B")]
            : [AppTheme.crewEmerald, Color(hex: "047857")]

        return ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: gradientColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: (imposter ? AppTheme.imposterRed : AppTheme.crewEmerald).opacity(0.32),
                        radius: 18, x: 0, y: 10)

            VStack(spacing: 16) {
                // Role badge
                Label(imposter ? "IMPOSTER" : "CREW", systemImage: imposter ? "theatermasks.fill" : "checkmark.shield.fill")
                    .font(.caption.weight(.heavy))
                    .tracking(1.6)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(.white.opacity(0.2)))

                if imposter {
                    Text("Blend In")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    VStack(spacing: 8) {
                        if viewModel.settings.showCategoryToImposter, let category = viewModel.activeCategory {
                            infoPill(label: "Category", value: category.name)
                        }
                        if viewModel.settings.showHintToImposter,
                           let hint = viewModel.activeWord?.imposterHint,
                           !hint.isEmpty {
                            infoPill(label: "Subtle Hint", value: hint)
                        }
                        if !viewModel.settings.showCategoryToImposter && !viewModel.settings.showHintToImposter {
                            Text("No hints enabled. Listen closely and improvise.")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.85))
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(.horizontal, 16)
                } else {
                    if let category = viewModel.activeCategory {
                        Text(category.name.uppercased())
                            .font(.caption.weight(.semibold))
                            .tracking(1.4)
                            .foregroundStyle(.white.opacity(0.8))
                    }

                    Text(viewModel.activeWord?.word ?? "")
                        .font(.system(size: 36, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 14)

                    Text("Give a clever clue without saying this word.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }

                Spacer(minLength: 0)

                Text("Tap card again to hide")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.72))
            }
            .padding(.vertical, 26)
            .padding(.horizontal, 16)
        }
    }

    private func infoPill(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label.uppercased())
                .font(.caption2.weight(.bold))
                .tracking(1.1)
                .foregroundStyle(.white.opacity(0.75))
            Text(value)
                .font(.headline.weight(.semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.white.opacity(0.16))
        )
    }
}
