import SwiftUI

struct SetupView: View {
    @EnvironmentObject private var viewModel: GameViewModel
    @Binding var showPreferences: Bool

    @State private var newPlayerName = ""
    @State private var editingPlayer: Player?
    @State private var editedPlayerName = ""
    @State private var showCategoryPicker = false
    @FocusState private var isAddFieldFocused: Bool

    private let timerOptions: [(label: String, seconds: Int)] = [
        ("1m", 60),
        ("2m", 120),
        ("3m", 180),
        ("5m", 300)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    heroHeader
                    playersCard
                    categoriesCard
                    rulesCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 110)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        HapticManager.shared.tap()
                        showPreferences = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.body.weight(.semibold))
                    }
                    .accessibilityLabel("Preferences")
                }
            }
            .safeAreaInset(edge: .bottom) {
                startFooter
            }
            .sheet(isPresented: $showCategoryPicker) {
                CategoryPickerView()
                    .environmentObject(viewModel)
            }
            .alert("Rename Player", isPresented: Binding(
                get: { editingPlayer != nil },
                set: { if !$0 { editingPlayer = nil } }
            )) {
                TextField("Player name", text: $editedPlayerName)
                    .textInputAutocapitalization(.words)
                Button("Cancel", role: .cancel) { editingPlayer = nil }
                Button("Save") {
                    if let player = editingPlayer {
                        viewModel.updatePlayer(id: player.id, newName: editedPlayerName)
                    }
                    editingPlayer = nil
                }
            } message: {
                Text("Enter a new name for this player.")
            }
        }
    }

    // MARK: - Sections

    private var heroHeader: some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.primaryAccent, AppTheme.imposterRed],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 56, height: 56)
                Image(systemName: "theatermasks.fill")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Imposter")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                Text("Pass, bluff, deduce, and catch the fake.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(.vertical, 4)
    }

    private var playersCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Players (\(viewModel.players.count))", systemImage: "person.3.fill")
                        .font(.headline)
                    Spacer()
                    Button {
                        viewModel.resetToDefaultRoster()
                    } label: {
                        Text("Reset Defaults")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.primaryAccent)
                    }
                }

                // Add player row
                HStack(spacing: 10) {
                    TextField("Add player name...", text: $newPlayerName)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .focused($isAddFieldFocused)
                        .onSubmit(commitAddPlayer)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(.tertiarySystemGroupedBackground))
                        )

                    Button(action: commitAddPlayer) {
                        Image(systemName: "plus")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 42, height: 42)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(newPlayerName.trimmingCharacters(in: .whitespaces).isEmpty
                                          ? Color.gray.opacity(0.4)
                                          : AppTheme.primaryAccent)
                            )
                    }
                    .disabled(newPlayerName.trimmingCharacters(in: .whitespaces).isEmpty)
                }

                // Roster list
                VStack(spacing: 8) {
                    ForEach(viewModel.players) { player in
                        HStack(spacing: 12) {
                            PlayerAvatar(name: player.name, tint: AppTheme.primaryAccent, size: 36)

                            Text(player.name)
                                .font(.body.weight(.medium))
                                .lineLimit(1)

                            Spacer()

                            Button {
                                editingPlayer = player
                                editedPlayerName = player.name
                                HapticManager.shared.selection()
                            } label: {
                                Image(systemName: "pencil")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.secondary)
                                    .frame(width: 32, height: 32)
                                    .background(Circle().fill(Color(.tertiarySystemGroupedBackground)))
                            }
                            .accessibilityLabel("Edit \(player.name)")

                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                                    viewModel.removePlayer(id: player.id)
                                }
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(viewModel.players.count > 3 ? Color.secondary : Color.secondary.opacity(0.3))
                                    .frame(width: 32, height: 32)
                                    .background(Circle().fill(Color(.tertiarySystemGroupedBackground)))
                            }
                            .disabled(viewModel.players.count <= 3)
                            .accessibilityLabel("Remove \(player.name)")
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color(.tertiarySystemGroupedBackground).opacity(0.55))
                        )
                    }
                }

                if viewModel.players.count < 3 {
                    Text("Add at least 3 players to start.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.imposterRed)
                }
            }
        }
    }

    private var categoriesCard: some View {
        Button {
            HapticManager.shared.tap()
            showCategoryPicker = true
        } label: {
            SurfaceCard {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(AppTheme.warmAmber.opacity(0.16))
                            .frame(width: 44, height: 44)
                        Image(systemName: "square.grid.2x2.fill")
                            .font(.title3)
                            .foregroundStyle(AppTheme.warmAmber)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Word Categories")
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text(viewModel.selectedCategoriesSummary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .buttonStyle(ScalePressButtonStyle())
    }

    private var rulesCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 16) {
                Label("Match Settings", systemImage: "gamecontroller.fill")
                    .font(.headline)

                // Imposter Count
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Imposters")
                            .font(.subheadline.weight(.semibold))
                        Text("Max \(viewModel.maxImpostersAllowed) for \(viewModel.players.count) players")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Stepper(
                        value: $viewModel.settings.imposterCount,
                        in: 1...viewModel.maxImpostersAllowed
                    ) {
                        Text("\(viewModel.settings.imposterCount)")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(AppTheme.imposterRed)
                            .frame(minWidth: 24, alignment: .trailing)
                    }
                    .fixedSize()
                }

                Divider()

                // Round Timer
                VStack(alignment: .leading, spacing: 8) {
                    Text("Discussion Timer")
                        .font(.subheadline.weight(.semibold))
                    HStack(spacing: 8) {
                        ForEach(timerOptions, id: \.seconds) { option in
                            let selected = viewModel.settings.roundDurationSeconds == option.seconds
                            Button {
                                viewModel.settings.roundDurationSeconds = option.seconds
                                HapticManager.shared.selection()
                            } label: {
                                Text(option.label)
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .foregroundStyle(selected ? .white : .primary)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(selected ? AppTheme.primaryAccent : Color(.tertiarySystemGroupedBackground))
                                    )
                            }
                            .buttonStyle(ScalePressButtonStyle())
                        }
                    }
                }

                Divider()

                // Hints
                Toggle(isOn: $viewModel.settings.showCategoryToImposter) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Show Category to Imposter")
                            .font(.subheadline.weight(.medium))
                        Text("Gives the Imposter the topic name only.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(AppTheme.primaryAccent)

                Toggle(isOn: $viewModel.settings.showHintToImposter) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Imposter Subtle Hint")
                            .font(.subheadline.weight(.medium))
                        Text("Provides a vague clue to help them blend in.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(AppTheme.primaryAccent)

                Divider()

                // Voting Style
                VStack(alignment: .leading, spacing: 8) {
                    Text("Voting Mode")
                        .font(.subheadline.weight(.semibold))
                    Picker("Voting Mode", selection: $viewModel.settings.votingStyle) {
                        ForEach(VotingStyle.allCases) { style in
                            Text(style.rawValue).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text(viewModel.settings.votingStyle.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var startFooter: some View {
        VStack(spacing: 0) {
            Divider()
            PrimaryActionButton(
                title: "Start Game",
                icon: "play.fill",
                tint: AppTheme.primaryAccent,
                isDisabled: !viewModel.canStartGame
            ) {
                isAddFieldFocused = false
                viewModel.startNewGame()
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
        }
        .background(.ultraThinMaterial)
    }

    private func commitAddPlayer() {
        let trimmed = newPlayerName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
            viewModel.addPlayer(named: trimmed)
        }
        newPlayerName = ""
    }
}
