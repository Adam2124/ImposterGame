import Foundation

// MARK: - Player

struct Player: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var isEliminated: Bool = false

    init(id: UUID = UUID(), name: String, isEliminated: Bool = false) {
        self.id = id
        self.name = name
        self.isEliminated = isEliminated
    }

    static let defaultRosterNames: [String] = [
        "Ahmad",
        "Adam",
        "Muneeb",
        "Abaid",
        "Muhammad",
        "Amir"
    ]

    static func defaultRoster() -> [Player] {
        defaultRosterNames.map { Player(name: $0) }
    }
}

// MARK: - Word & Category

struct WordEntry: Identifiable, Codable, Hashable {
    let id: UUID
    var word: String
    var imposterHint: String

    init(id: UUID = UUID(), word: String, imposterHint: String = "") {
        self.id = id
        self.word = word
        self.imposterHint = imposterHint
    }
}

struct WordCategory: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var symbol: String
    var accentHex: String
    var words: [WordEntry]
    var isCustom: Bool

    init(
        id: UUID = UUID(),
        name: String,
        symbol: String = "sparkles",
        accentHex: String = "6366F1",
        words: [WordEntry],
        isCustom: Bool = false
    ) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.accentHex = accentHex
        self.words = words
        self.isCustom = isCustom
    }
}

// MARK: - Settings

enum VotingStyle: String, Codable, CaseIterable, Identifiable {
    case groupVote = "Group Vote"
    case secretBallot = "Secret Ballot"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .groupVote:
            return "Discuss aloud and tap the group's chosen suspect."
        case .secretBallot:
            return "Pass the device so each player votes privately."
        }
    }
}

enum AppearancePreference: String, Codable, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var id: String { rawValue }
}

struct GameSettings: Codable, Equatable {
    var imposterCount: Int = 1
    var roundDurationSeconds: Int = 180
    var showCategoryToImposter: Bool = true
    var showHintToImposter: Bool = true
    var votingStyle: VotingStyle = .groupVote
    var hapticsEnabled: Bool = true
    var soundEnabled: Bool = true
    var appearance: AppearancePreference = .system
    /// Empty set means "All Categories (Random Mix)".
    var selectedCategoryIDs: Set<UUID> = []
}

// MARK: - Game State & Phases

enum GamePhase: Equatable {
    case setup
    case reveal
    case discussion
    case voting
    case roundOutcome
    case gameOver
}

enum GameWinner: Equatable {
    case crew
    case imposters
}

struct RoundElimination: Equatable {
    let eliminatedPlayer: Player?
    let wasImposter: Bool
    let wasTieOrSkipped: Bool
    let voteCounts: [UUID: Int]
}
