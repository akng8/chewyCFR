import Foundation

// MARK: - Game Variant System

enum GameVariant: String, CaseIterable, Identifiable {
    case nlhe = "No-Limit Hold'em"
    case plo = "Pot-Limit Omaha"
    case plo5 = "5-Card Omaha"
    case shortDeck = "Short Deck"
    case deuce7Single = "2-7 Single Draw"
    case deuce7Triple = "2-7 Triple Draw"

    var id: String { rawValue }

    var config: GameConfig {
        switch self {
        case .nlhe:
            return GameConfig(
                holeCards: 2,
                boardCards: 5,
                useCards: .any,
                deckType: .standard,
                bettingStructure: .noLimit,
                handRanking: .standard,
                gameType: .flop,
                drawRounds: 0
            )
        case .plo:
            return GameConfig(
                holeCards: 4,
                boardCards: 5,
                useCards: .exactly(hole: 2, board: 3),
                deckType: .standard,
                bettingStructure: .potLimit,
                handRanking: .standard,
                gameType: .flop,
                drawRounds: 0
            )
        case .plo5:
            return GameConfig(
                holeCards: 5,
                boardCards: 5,
                useCards: .exactly(hole: 2, board: 3),
                deckType: .standard,
                bettingStructure: .potLimit,
                handRanking: .standard,
                gameType: .flop,
                drawRounds: 0
            )
        case .shortDeck:
            return GameConfig(
                holeCards: 2,
                boardCards: 5,
                useCards: .any,
                deckType: .shortDeck,
                bettingStructure: .noLimit,
                handRanking: .shortDeck,
                gameType: .flop,
                drawRounds: 0
            )
        case .deuce7Single:
            return GameConfig(
                holeCards: 5,
                boardCards: 0,  // No board in draw poker
                useCards: .allHole,
                deckType: .standard,
                bettingStructure: .noLimit,
                handRanking: .deuce7Lowball,
                gameType: .draw,
                drawRounds: 1
            )
        case .deuce7Triple:
            return GameConfig(
                holeCards: 5,
                boardCards: 0,  // No board in draw poker
                useCards: .allHole,
                deckType: .standard,
                bettingStructure: .noLimit,
                handRanking: .deuce7Lowball,
                gameType: .draw,
                drawRounds: 3
            )
        }
    }
}

// MARK: - Game Configuration

struct GameConfig {
    let holeCards: Int
    let boardCards: Int
    let useCards: CardUsageRule
    let deckType: DeckType
    let bettingStructure: BettingStructure
    let handRanking: HandRankingSystem
    let gameType: GameType
    let drawRounds: Int  // 0 for flop games, 1 for single draw, 3 for triple draw
}

enum GameType {
    case flop    // Community card games (Hold'em, Omaha)
    case draw    // Draw poker (2-7, A-5)
    case stud    // Stud games (not yet implemented)
}

enum CardUsageRule {
    case any  // Use any combination (Hold'em)
    case exactly(hole: Int, board: Int)  // Must use exactly X from hole, Y from board (Omaha)
    case allHole  // Must use all hole cards (draw poker)
}

enum DeckType {
    case standard  // 52 cards
    case shortDeck  // 36 cards (6-A)

    var ranks: [Card.Rank] {
        switch self {
        case .standard:
            return Card.Rank.allCases
        case .shortDeck:
            return [.six, .seven, .eight, .nine, .ten, .jack, .queen, .king, .ace]
        }
    }

    var totalCards: Int {
        ranks.count * 4  // 4 suits
    }
}

enum BettingStructure {
    case noLimit
    case potLimit
    case fixedLimit

    var allowsOverbetting: Bool {
        self == .noLimit
    }

    func maxBetSize(pot: Float, effectiveStack: Float) -> Float {
        switch self {
        case .noLimit:
            return effectiveStack
        case .potLimit:
            return pot
        case .fixedLimit:
            return pot * 0.5  // Simplified fixed limit
        }
    }
}

enum HandRankingSystem {
    case standard
    case shortDeck  // Flush beats full house
    case deuce7Lowball  // 2-7 lowball (worst high hand wins)

    var description: String {
        switch self {
        case .standard:
            return "Standard poker hand rankings"
        case .shortDeck:
            return "Short Deck rankings (Flush > Full House)"
        case .deuce7Lowball:
            return "2-7 Lowball (A-high is worst, straights/flushes count)"
        }
    }

    var isLowball: Bool {
        self == .deuce7Lowball
    }

    var nutHand: String {
        switch self {
        case .standard, .shortDeck:
            return "Royal Flush"
        case .deuce7Lowball:
            return "7-5-4-3-2 (The Wheel)"
        }
    }
}

// MARK: - Hand Type for different variants

extension HandType {
    static func allHandTypes(for variant: GameVariant) -> [HandType] {
        let config = variant.config
        let ranks = config.deckType.ranks

        // For now, return standard hand types
        // In a full implementation, this would generate all possible combinations
        // based on the number of hole cards
        return allHandTypes
    }
}

// MARK: - Range for different variants

extension Range {
    func generateCombinations(for variant: GameVariant) -> Int {
        let config = variant.config

        switch config.holeCards {
        case 2:
            // Standard Hold'em: 169 hand types
            return totalCombos
        case 4:
            // PLO: C(52,4) = 270,725 possible hands
            // Grouped into types: much more complex
            return totalCombos * 100  // Simplified estimate
        case 5:
            // PLO5: C(52,5) = 2,598,960 possible hands
            return totalCombos * 1000  // Simplified estimate
        default:
            return totalCombos
        }
    }
}

// MARK: - Betting Tree for different structures

extension BettingTree {
    static func create(
        variant: GameVariant,
        potSize: Float,
        effectiveStack: Float,
        betSizes: [Street: [Float]],
        raiseSizes: [Street: [Float]],
        allowRaises: Bool
    ) -> BettingTree {
        let config = variant.config

        // Adjust bet sizes based on betting structure
        var adjustedBetSizes = betSizes
        var adjustedRaiseSizes = raiseSizes

        if config.bettingStructure == .potLimit {
            // For pot limit, cap all bets at 1.0 (pot-sized)
            for (street, sizes) in betSizes {
                adjustedBetSizes[street] = sizes.map { min($0, 1.0) }
            }
            for (street, sizes) in raiseSizes {
                adjustedRaiseSizes[street] = sizes.map { min($0, 1.0) }
            }
        }

        return BettingTree(
            potSize: potSize,
            effectiveStack: effectiveStack,
            betSizes: adjustedBetSizes,
            raiseSizes: adjustedRaiseSizes,
            allowRaises: allowRaises
        )
    }
}
