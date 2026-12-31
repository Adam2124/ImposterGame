import SwiftUI

struct VotingView: View {
    @EnvironmentObject private var viewModel: GameViewModel
    @State private var pendingSecretTarget: UUID?
    @State private var selectedSkipInSecret = false

    var body: some View {
        VStack(spacing: 16) {
            topHeader

            if viewModel.settings.votingStyle == .groupVote {
                groupVoteContent
            } else {
                secretBallotContent
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
    }

    private var topHeader: some View {
        HStack {
            Button {
                viewModel.beginDiscussionPhase()
            } label: {
                Label("Back", systemImage: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(viewModel.settings.votingStyle == .groupVote ? "Group Vote" : "Secret Ballot")
                .font(.subheadline.weight(.bold))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().fill(Color(.secondarySystemGroupedBackground)))

            Spacer()

            Color.clear.frame(width: 54, height: 20)
        }
    }

    // MARK: - Group Vote

    private var groupVoteContent: some View {
        VStack(spacing: 16) {
            VStack(spacing: 6) {
                Text("Who is the Imposter?")
                    .font(.system(.title, design: .rounded, weight: .bold))
                Text("Select the player your group voted to eliminate.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 4)

            ScrollView {
                VStack(spacing: 10) {
                    ForEach(viewModel.activePlayers) { player in
                        let isSelected = viewModel.selectedGroupSuspectID == player.id
                        Button {
                            viewModel.selectedGroupSuspectID = player.id
                            HapticManager.shared.selection()
                        } label: {
                            HStack(spacing: 14) {
                                PlayerAvatar(
                                    name: player.name,
                                    tint: isSelected ? AppTheme.imposterRed : AppTheme.primaryAccent,
                                    size: 42
                                )
                                Text(player.name)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                    .font(.title2)
                                    .foregroundStyle(isSelected ? AppTheme.imposterRed : Color(.tertiaryLabel))
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(Color(.secondarySystemGroupedBackground))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(isSelected ? AppTheme.imposterRed : Color.clear, lineWidth: 2)
                            )
                        }
                        .buttonStyle(ScalePressButtonStyle())
                    }
                }
                .padding(.vertical, 4)
            }

            VStack(spacing: 10) {
                PrimaryActionButton(
                    title: eliminateButtonTitle,
                    icon: "person.fill.xmark",
                    tint: AppTheme.imposterRed,
                    isDisabled: viewModel.selectedGroupSuspectID == nil
                ) {
                    viewModel.confirmGroupVote(suspectID: viewModel.selectedGroupSuspectID)
                }

                SecondaryActionButton(title: "Skip Vote (Tie / Unsure)", icon: "forward.fill") {
                    viewModel.confirmGroupVote(suspectID: nil)
                }
            }
        }
    }

    private var eliminateButtonTitle: String {
        if let id = viewModel.selectedGroupSuspectID,
           let target = viewModel.activePlayers.first(where: { $0.id == id }) {
            return "Eliminate \(target.name)"
        }
        return "Select a Suspect"
    }

    // MARK: - Secret Ballot

    @ViewBuilder
    private var secretBallotContent: some View {
        if let voter = viewModel.currentSecretVoter {
            if !viewModel.isSecretVoterReady {
                Spacer()
                SurfaceCard(padding: 28) {
                    VStack(spacing: 18) {
                        PlayerAvatar(name: voter.name, tint: AppTheme.primaryAccent, size: 68)

                        VStack(spacing: 6) {
                            Text("PASS DEVICE TO")
                                .font(.caption.weight(.bold))
                                .tracking(1.4)
                                .foregroundStyle(.secondary)
                            Text(voter.name)
                                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            Text("Voter \(viewModel.secretVoterIndex + 1) of \(viewModel.activePlayers.count)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        PrimaryActionButton(title: "I'm \(voter.name) — Cast Vote", icon: "lock.open.fill") {
                            pendingSecretTarget = nil
                            selectedSkipInSecret = false
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                viewModel.isSecretVoterReady = true
                            }
                            HapticManager.shared.tap()
                        }
                    }
                }
                Spacer()
            } else {
                VStack(spacing: 14) {
                    VStack(spacing: 4) {
                        Text("\(voter.name)'s Secret Vote")
                            .font(.title2.weight(.bold))
                        Text("Choose who you suspect, or skip.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    ScrollView {
                        VStack(spacing: 10) {
                            ForEach(viewModel.activePlayers.filter { $0.id != voter.id }) { candidate in
                                let isSelected = !selectedSkipInSecret && pendingSecretTarget == candidate.id
                                Button {
                                    pendingSecretTarget = candidate.id
                                    selectedSkipInSecret = false
                                    HapticManager.shared.selection()
                                } label: {
                                    HStack(spacing: 14) {
                                        PlayerAvatar(
                                            name: candidate.name,
                                            tint: isSelected ? AppTheme.imposterRed : AppTheme.primaryAccent,
                                            size: 40
                                        )
                                        Text(candidate.name)
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                            .font(.title2)
                                            .foregroundStyle(isSelected ? AppTheme.imposterRed : Color(.tertiaryLabel))
                                    }
                                    .padding(14)
                                    .background(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .fill(Color(.secondarySystemGroupedBackground))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .strokeBorder(isSelected ? AppTheme.imposterRed : Color.clear, lineWidth: 2)
                                    )
                                }
                                .buttonStyle(ScalePressButtonStyle())
                            }

                            // Skip ballot option
                            Button {
                                pendingSecretTarget = nil
                                selectedSkipInSecret = true
                                HapticManager.shared.selection()
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: "forward.circle.fill")
                                        .font(.title2)
                                        .foregroundStyle(selectedSkipInSecret ? AppTheme.warmAmber : .secondary)
                                    Text("Skip Vote")
                                        .font(.headline)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: selectedSkipInSecret ? "checkmark.circle.fill" : "circle")
                                        .font(.title2)
                                        .foregroundStyle(selectedSkipInSecret ? AppTheme.warmAmber : Color(.tertiaryLabel))
                                }
                                .padding(14)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(Color(.secondarySystemGroupedBackground))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(selectedSkipInSecret ? AppTheme.warmAmber : Color.clear, lineWidth: 2)
                                )
                            }
                            .buttonStyle(ScalePressButtonStyle())
                        }
                    }

                    PrimaryActionButton(
                        title: "Lock In Vote",
                        icon: "checkmark.seal.fill",
                        tint: AppTheme.primaryAccent,
                        isDisabled: pendingSecretTarget == nil && !selectedSkipInSecret
                    ) {
                        viewModel.castSecretVote(targetID: selectedSkipInSecret ? nil : pendingSecretTarget)
                    }
                }
            }
        }
    }
}
