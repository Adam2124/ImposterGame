import Combine
import Foundation
import SwiftUI

@MainActor
final class GameViewModel: ObservableObject {
    // MARK: - Persistence Keys

    private enum StorageKey {
        static let players = "imposter.players.v1"
        static let customCategories = "imposter.customCategories.v1"
        static let settings = "imposter.settings.v1"
    }

    // MARK: - Published State

    @Published var players: [Player] = Player.defaultRoster() {
        didSet {
            clampImposterCount()
            persistPlayers()
        }
    }

    @Published var customCategories: [WordCategory] = [] {
        didSet { persistCustomCategories() }
    }

    @Published var settings: GameSettings = GameSettings() {
        didSet {
            syncFeedbackServices()
            persistSettings()
        }
    }

    @Published var phase: GamePhase = .setup

    // Active Match State
    @Published private(set) var activeCategory: WordCategory?
    @Published private(set) var activeWord: WordEntry?
    @Published private(set) var imposterIDs: Set<UUID> = []
    @Published private(set) var startingPlayerID: UUID?
    @Published private(set) var roundNumber: Int = 1

    // Reveal Phase
    @Published var revealIndex: Int = 0
    @Published var isCardRevealed: Bool = false

    // Discussion Phase
    @Published var remainingSeconds: Int = 180
    @Published var isTimerRunning: Bool = false
    @Published var currentPromptIndex: Int = 0

    // Voting Phase
    @Published var secretVoterIndex: Int = 0
    @Published var isSecretVoterReady: Bool = false
    @Published var ballotVotes: [UUID: UUID?] = [:] // voterID -> targetID (nil = skip)
    @Published var selectedGroupSuspectID: UUID?

    // Outcome / End State
    @Published private(set) var lastElimination: RoundElimination?
    @Published private(set) var winner: GameWinner?
    @Published private(set) var winReason: String = ""

    private var timerCancellable: AnyCancellable?
    private var usedWordIDs: Set<UUID> = []

    // MARK: - Init

    init() {
        loadPersistedState()
        syncFeedbackServices()
    }

    // MARK: - Computed Properties

    var allCategories: [WordCategory] {
        WordLibrary.builtInCategories + customCategories
    }

    var activePlayers: [Player] {
        players.filter { !$0.isEliminated }
    }

    var activeImposters: [Player] {
        activePlayers.filter { imposterIDs.contains($0.id) }
    }

    var activeCrew: [Player] {
        activePlayers.filter { !imposterIDs.contains($0.id) }
    }

    var allImposters: [Player] {
        players.filter { imposterIDs.contains($0.id) }
    }

    var maxImpostersAllowed: Int {
        max(1, (players.count - 1) / 2)
    }

    var canStartGame: Bool {
        players.count >= 3 && !eligibleWordPool().isEmpty
    }

    var currentRevealPlayer: Player? {
        guard revealIndex >= 0, revealIndex < players.count else { return nil }
        return players[revealIndex]
    }

    var currentSecretVoter: Player? {
        let voters = activePlayers
        guard secretVoterIndex >= 0, secretVoterIndex < voters.count else { return nil }
        return voters[secretVoterIndex]
    }

    var startingPlayer: Player? {
        players.first { $0.id == startingPlayerID }
    }

    var selectedCategoriesSummary: String {
        if settings.selectedCategoryIDs.isEmpty {
            return "All Categories (\(allCategories.count))"
        }
        let chosen = allCategories.filter { settings.selectedCategoryIDs.contains($0.id) }
        if chosen.isEmpty {
            return "All Categories (\(allCategories.count))"
        }
        if chosen.count == 1 {
            return chosen[0].name
        }
        return "\(chosen.count) Categories"
    }

    var currentCluePrompt: String {
        guard !WordLibrary.cluePrompts.isEmpty else { return "" }
        return WordLibrary.cluePrompts[currentPromptIndex % WordLibrary.cluePrompts.count]
    }

    var preferredColorScheme: ColorScheme? {
        switch settings.appearance {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    // MARK: - Player Roster Management

    func addPlayer(named rawName: String) {
        let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        players.append(Player(name: trimmed))
        HapticManager.shared.tap()
        SoundManager.shared.play(.tap)
    }

    func updatePlayer(id: UUID, newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = players.firstIndex(where: { $0.id == id }) else { return }
        players[idx].name = trimmed
        HapticManager.shared.selection()
    }

    func removePlayer(id: UUID) {
        guard players.count > 3 else {
            HapticManager.shared.warning()
            return
        }
        players.removeAll { $0.id == id }
        HapticManager.shared.tap()
    }

    func movePlayers(from source: IndexSet, to destination: Int) {
        players.move(fromOffsets: source, toOffset: destination)
        HapticManager.shared.selection()
    }

    func resetToDefaultRoster() {
        players = Player.defaultRoster()
        HapticManager.shared.success()
        SoundManager.shared.play(.tap)
    }

    private func clampImposterCount() {
        let maxAllowed = maxImpostersAllowed
        if settings.imposterCount > maxAllowed {
            settings.imposterCount = maxAllowed
        }
        if settings.imposterCount < 1 {
            settings.imposterCount = 1
        }
    }

    // MARK: - Custom Category Management

    func toggleCategorySelection(_ id: UUID) {
        if settings.selectedCategoryIDs.contains(id) {
            settings.selectedCategoryIDs.remove(id)
        } else {
            settings.selectedCategoryIDs.insert(id)
        }
        HapticManager.shared.selection()
    }

    func selectAllCategories() {
        settings.selectedCategoryIDs.removeAll()
        HapticManager.shared.selection()
    }

    func saveCustomCategory(_ category: WordCategory) {
        var cleaned = category
        cleaned.isCustom = true
        cleaned.words = category.words.filter { !$0.word.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !cleaned.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !cleaned.words.isEmpty else {
            return
        }

        if let idx = customCategories.firstIndex(where: { $0.id == cleaned.id }) {
            customCategories[idx] = cleaned
        } else {
            customCategories.append(cleaned)
        }
        HapticManager.shared.success()
        SoundManager.shared.play(.tap)
    }

    func deleteCustomCategory(id: UUID) {
        customCategories.removeAll { $0.id == id }
        settings.selectedCategoryIDs.remove(id)
        HapticManager.shared.tap()
    }

    // MARK: - Match Lifecycle

    func startNewGame() {
        guard canStartGame else {
            HapticManager.shared.error()
            return
        }

        stopTimer()

        // Reset player elimination flags
        for i in players.indices {
            players[i].isEliminated = false
        }

        // Pick category & word without immediate repeats
        let pool = eligibleWordPool()
        let freshPool = pool.filter { !usedWordIDs.contains($0.word.id) }
        let selectionPool = freshPool.isEmpty ? pool : freshPool
        if freshPool.isEmpty {
            usedWordIDs.removeAll()
        }

        guard let picked = selectionPool.randomElement() else { return }
        activeCategory = picked.category
        activeWord = picked.word
        usedWordIDs.insert(picked.word.id)

        // Assign imposters randomly
        let count = min(settings.imposterCount, maxImpostersAllowed)
        let shuffledIDs = players.map(\.id).shuffled()
        imposterIDs = Set(shuffledIDs.prefix(count))

        // Choose random starting speaker
        startingPlayerID = players.randomElement()?.id

        // Reset round state
        roundNumber = 1
        revealIndex = 0
        isCardRevealed = false
        remainingSeconds = settings.roundDurationSeconds
        currentPromptIndex = Int.random(in: 0..<WordLibrary.cluePrompts.count)
        lastElimination = nil
        winner = nil
        winReason = ""
        resetVotingState()

        HapticManager.shared.success()
        SoundManager.shared.play(.tap)
        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
            phase = .reveal
        }
    }

    func isImposter(_ player: Player) -> Bool {
        imposterIDs.contains(player.id)
    }

    // MARK: - Pass-and-Play Reveal

    func toggleRevealCard() {
        guard let player = currentRevealPlayer else { return }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
            isCardRevealed.toggle()
        }

        if isCardRevealed {
            if isImposter(player) {
                HapticManager.shared.imposterReveal()
                SoundManager.shared.play(.revealImposter)
            } else {
                HapticManager.shared.reveal()
                SoundManager.shared.play(.revealCrew)
            }
        } else {
            HapticManager.shared.tap()
            SoundManager.shared.play(.hide)
        }
    }

    func advanceRevealToNextPlayer() {
        HapticManager.shared.tap()
        SoundManager.shared.play(.hide)

        if revealIndex + 1 < players.count {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.85)) {
                isCardRevealed = false
                revealIndex += 1
            }
        } else {
            isCardRevealed = false
            beginDiscussionPhase()
        }
    }

    // MARK: - Discussion & Timer

    func beginDiscussionPhase() {
        remainingSeconds = settings.roundDurationSeconds
        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
            phase = .discussion
        }
        startTimer()
    }

    func startTimer() {
        guard remainingSeconds > 0 else { return }
        stopTimer()
        isTimerRunning = true
        timerCancellable = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self else { return }
                if self.remainingSeconds > 0 {
                    self.remainingSeconds -= 1
                    if self.remainingSeconds <= 10 && self.remainingSeconds > 0 {
                        HapticManager.shared.selection()
                        SoundManager.shared.play(.tick)
                    } else if self.remainingSeconds == 0 {
                        self.stopTimer()
                        HapticManager.shared.warning()
                        SoundManager.shared.play(.timerEnd)
                    }
                } else {
                    self.stopTimer()
                }
            }
    }

    func toggleTimer() {
        if isTimerRunning {
            stopTimer()
        } else {
            startTimer()
        }
        HapticManager.shared.tap()
    }

    func addTimerSeconds(_ delta: Int) {
        remainingSeconds = max(0, remainingSeconds + delta)
        HapticManager.shared.selection()
    }

    func resetTimer() {
        stopTimer()
        remainingSeconds = settings.roundDurationSeconds
        HapticManager.shared.tap()
    }

    func stopTimer() {
        isTimerRunning = false
        timerCancellable?.cancel()
        timerCancellable = nil
    }

    func nextCluePrompt() {
        currentPromptIndex = (currentPromptIndex + 1) % WordLibrary.cluePrompts.count
        HapticManager.shared.selection()
        SoundManager.shared.play(.tap)
    }

    // MARK: - Voting

    func beginVotingPhase() {
        stopTimer()
        resetVotingState()
        HapticManager.shared.tap()
        SoundManager.shared.play(.tap)
        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
            phase = .voting
        }
    }

    private func resetVotingState() {
        secretVoterIndex = 0
        isSecretVoterReady = false
        ballotVotes = [:]
        selectedGroupSuspectID = nil
    }

    func confirmGroupVote(suspectID: UUID?) {
        HapticManager.shared.reveal()
        SoundManager.shared.play(.vote)

        if let suspectID {
            resolveElimination(targetID: suspectID, voteCounts: [suspectID: activePlayers.count])
        } else {
            resolveNoElimination(voteCounts: [:])
        }
    }

    func castSecretVote(targetID: UUID?) {
        guard let voter = currentSecretVoter else { return }
        ballotVotes[voter.id] = targetID
        HapticManager.shared.tap()
        SoundManager.shared.play(.vote)

        let voters = activePlayers
        if secretVoterIndex + 1 < voters.count {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
                isSecretVoterReady = false
                secretVoterIndex += 1
            }
        } else {
            tallySecretBallots()
        }
    }

    private func tallySecretBallots() {
        var counts: [UUID: Int] = [:]
        var skipCount = 0

        for (_, voteTarget) in ballotVotes {
            if let id = voteTarget {
                counts[id, default: 0] += 1
            } else {
                skipCount += 1
            }
        }

        let maxVotes = counts.values.max() ?? 0
        let leaders = counts.filter { $0.value == maxVotes }.map(\.key)

        if maxVotes == 0 || skipCount >= maxVotes || leaders.count != 1 {
            resolveNoElimination(voteCounts: counts)
        } else if let eliminatedID = leaders.first {
            resolveElimination(targetID: eliminatedID, voteCounts: counts)
        }
    }

    private func resolveNoElimination(voteCounts: [UUID: Int]) {
        lastElimination = RoundElimination(
            eliminatedPlayer: nil,
            wasImposter: false,
            wasTieOrSkipped: true,
            voteCounts: voteCounts
        )
        evaluateVictoryOrContinue()
    }

    private func resolveElimination(targetID: UUID, voteCounts: [UUID: Int]) {
        guard let idx = players.firstIndex(where: { $0.id == targetID }) else { return }
        players[idx].isEliminated = true
        let eliminated = players[idx]
        let wasImp = imposterIDs.contains(eliminated.id)

        lastElimination = RoundElimination(
            eliminatedPlayer: eliminated,
            wasImposter: wasImp,
            wasTieOrSkipped: false,
            voteCounts: voteCounts
        )

        evaluateVictoryOrContinue()
    }

    private func evaluateVictoryOrContinue() {
        let remainingImposters = activeImposters.count
        let remainingCrew = activeCrew.count

        if remainingImposters == 0 {
            winner = .crew
            winReason = "Every Imposter has been uncovered and voted out."
            HapticManager.shared.success()
            SoundManager.shared.play(.crewWin)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                phase = .gameOver
            }
        } else if remainingImposters >= remainingCrew {
            winner = .imposters
            winReason = "The Imposters now match or outnumber the Crew."
            HapticManager.shared.error()
            SoundManager.shared.play(.imposterWin)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                phase = .gameOver
            }
        } else {
            // Game continues — show round elimination reveal first.
            if lastElimination?.wasImposter == true {
                HapticManager.shared.success()
                SoundManager.shared.play(.revealCrew)
            } else {
                HapticManager.shared.warning()
                SoundManager.shared.play(.revealImposter)
            }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                phase = .roundOutcome
            }
        }
    }

    func continueToNextDiscussionRound() {
        roundNumber += 1
        startingPlayerID = activePlayers.randomElement()?.id
        currentPromptIndex = (currentPromptIndex + 1) % WordLibrary.cluePrompts.count
        beginDiscussionPhase()
    }

    func revealFullGameNow() {
        winner = activeImposters.isEmpty ? .crew : .imposters
        winReason = activeImposters.isEmpty
            ? "Crew uncovered the Imposter."
            : "The Imposter survived undetected."
        withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
            phase = .gameOver
        }
    }

    func returnToSetup() {
        stopTimer()
        for i in players.indices {
            players[i].isEliminated = false
        }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.86)) {
            phase = .setup
        }
    }

    // MARK: - Helpers

    private func eligibleWordPool() -> [(category: WordCategory, word: WordEntry)] {
        let categories: [WordCategory]
        if settings.selectedCategoryIDs.isEmpty {
            categories = allCategories
        } else {
            let filtered = allCategories.filter { settings.selectedCategoryIDs.contains($0.id) }
            categories = filtered.isEmpty ? allCategories : filtered
        }

        return categories.flatMap { cat in
            cat.words.map { (category: cat, word: $0) }
        }
    }

    private func syncFeedbackServices() {
        HapticManager.shared.isEnabled = settings.hapticsEnabled
        SoundManager.shared.isEnabled = settings.soundEnabled
    }

    // MARK: - Persistence

    private func loadPersistedState() {
        let defaults = UserDefaults.standard

        if let data = defaults.data(forKey: StorageKey.players),
           let decoded = try? JSONDecoder().decode([Player].self, from: data),
           decoded.count >= 3 {
            players = decoded.map { Player(id: $0.id, name: $0.name, isEliminated: false) }
        } else {
            players = Player.defaultRoster()
        }

        if let data = defaults.data(forKey: StorageKey.customCategories),
           let decoded = try? JSONDecoder().decode([WordCategory].self, from: data) {
            customCategories = decoded
        }

        if let data = defaults.data(forKey: StorageKey.settings),
           let decoded = try? JSONDecoder().decode(GameSettings.self, from: data) {
            settings = decoded
        }

        clampImposterCount()
    }

    private func persistPlayers() {
        if let data = try? JSONEncoder().encode(players) {
            UserDefaults.standard.set(data, forKey: StorageKey.players)
        }
    }

    private func persistCustomCategories() {
        if let data = try? JSONEncoder().encode(customCategories) {
            UserDefaults.standard.set(data, forKey: StorageKey.customCategories)
        }
    }

    private func persistSettings() {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: StorageKey.settings)
        }
    }
}
