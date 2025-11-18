import Foundation

// MARK: - 2-7 Lowball Hand Evaluator
// In 2-7 lowball, the goal is to make the WORST possible high hand
// - Straights and flushes COUNT AGAINST YOU (make your hand worse)
// - Aces are HIGH only (worst card)
// - Best hand: 7-5-4-3-2 (the "wheel" or "perfect seven")

struct Deuce7HandEvaluator {

    // MARK: - Hand Ranking

    enum HandRank: Int, Comparable {
        case straightFlush = 0      // Worst possible (e.g., A♠K♠Q♠J♠T♠)
        case quads = 1              // Four of a kind
        case fullHouse = 2          // Full house
        case flush = 3              // Flush (all same suit)
        case straight = 4           // Straight
        case trips = 5              // Three of a kind
        case twoPair = 6            // Two pair
        case pair = 7               // One pair
        case highCard = 8           // High card (best possible in 2-7)

        static func < (lhs: HandRank, rhs: HandRank) -> Bool {
            // Lower rawValue = worse hand in 2-7 lowball
            lhs.rawValue < rhs.rawValue
        }

        var description: String {
            switch self {
            case .straightFlush: return "Straight Flush"
            case .quads: return "Four of a Kind"
            case .fullHouse: return "Full House"
            case .flush: return "Flush"
            case .straight: return "Straight"
            case .trips: return "Three of a Kind"
            case .twoPair: return "Two Pair"
            case .pair: return "Pair"
            case .highCard: return "High Card"
            }
        }
    }

    struct EvaluatedHand: Comparable {
        let rank: HandRank
        let kickers: [Int]  // Sorted high to low (in 2-7, higher kickers are WORSE)

        static func < (lhs: EvaluatedHand, rhs: EvaluatedHand) -> Bool {
            if lhs.rank != rhs.rank {
                return lhs.rank < rhs.rank
            }
            // Compare kickers - HIGHER is WORSE in 2-7
            for (l, r) in zip(lhs.kickers, rhs.kickers) {
                if l != r {
                    return l > r  // REVERSED: higher kicker means worse hand
                }
            }
            return false  // Hands are equal
        }

        var description: String {
            let kickerStr = kickers.map { rankValue(from: $0) }.joined(separator: "-")
            return "\(rank.description): \(kickerStr)"
        }

        private func rankValue(from value: Int) -> String {
            switch value {
            case 14: return "A"
            case 13: return "K"
            case 12: return "Q"
            case 11: return "J"
            case 10: return "T"
            default: return "\(value)"
            }
        }
    }

    // MARK: - Main Evaluation

    static func evaluate(_ cards: [Card]) -> EvaluatedHand {
        precondition(cards.count == 5, "Must evaluate exactly 5 cards")

        let values = cards.map { deuce7Value($0.rank) }.sorted(by: >) // High to low
        let suits = cards.map { $0.suit }

        // Check for flush
        let isFlush = suits.allSatisfy { $0 == suits[0] }

        // Check for straight
        let isStraight = checkStraight(values)

        if isFlush && isStraight {
            return EvaluatedHand(rank: .straightFlush, kickers: values)
        }

        if isFlush {
            return EvaluatedHand(rank: .flush, kickers: values)
        }

        if isStraight {
            return EvaluatedHand(rank: .straight, kickers: values)
        }

        // Count rank frequencies
        let frequencies = Dictionary(grouping: values, by: { $0 })
            .mapValues { $0.count }

        let counts = frequencies.values.sorted(by: >)

        // Check for pairs, trips, quads
        if counts == [4, 1] {
            // Four of a kind
            let quadRank = frequencies.first(where: { $0.value == 4 })!.key
            let kicker = frequencies.first(where: { $0.value == 1 })!.key
            return EvaluatedHand(rank: .quads, kickers: [quadRank, kicker])
        }

        if counts == [3, 2] {
            // Full house
            let tripRank = frequencies.first(where: { $0.value == 3 })!.key
            let pairRank = frequencies.first(where: { $0.value == 2 })!.key
            return EvaluatedHand(rank: .fullHouse, kickers: [tripRank, pairRank])
        }

        if counts == [3, 1, 1] {
            // Three of a kind
            let tripRank = frequencies.first(where: { $0.value == 3 })!.key
            let kickers = frequencies.filter { $0.value == 1 }.keys.sorted(by: >)
            return EvaluatedHand(rank: .trips, kickers: [tripRank] + kickers)
        }

        if counts == [2, 2, 1] {
            // Two pair
            let pairRanks = frequencies.filter { $0.value == 2 }.keys.sorted(by: >)
            let kicker = frequencies.first(where: { $0.value == 1 })!.key
            return EvaluatedHand(rank: .twoPair, kickers: Array(pairRanks) + [kicker])
        }

        if counts == [2, 1, 1, 1] {
            // One pair
            let pairRank = frequencies.first(where: { $0.value == 2 })!.key
            let kickers = frequencies.filter { $0.value == 1 }.keys.sorted(by: >)
            return EvaluatedHand(rank: .pair, kickers: [pairRank] + kickers)
        }

        // High card (best possible in 2-7!)
        return EvaluatedHand(rank: .highCard, kickers: values)
    }

    // MARK: - Helper Functions

    /// In 2-7, Ace is high (14), and we use standard values
    private static func deuce7Value(_ rank: Card.Rank) -> Int {
        switch rank {
        case .ace: return 14      // Ace is HIGH in 2-7
        case .king: return 13
        case .queen: return 12
        case .jack: return 11
        case .ten: return 10
        case .nine: return 9
        case .eight: return 8
        case .seven: return 7
        case .six: return 6
        case .five: return 5
        case .four: return 4
        case .three: return 3
        case .two: return 2
        }
    }

    /// Check if values form a straight
    private static func checkStraight(_ sortedValues: [Int]) -> Bool {
        // Check for wheel straight (A-2-3-4-5) - this is TERRIBLE in 2-7
        if sortedValues == [14, 5, 4, 3, 2] {
            return true
        }

        // Check for regular straight
        for i in 0..<4 {
            if sortedValues[i] - sortedValues[i + 1] != 1 {
                return false
            }
        }
        return true
    }

    // MARK: - Draw Analysis

    /// Determine which cards to discard for optimal draw
    /// Returns cards sorted from worst to best (highest rank first in 2-7)
    /// The caller decides how many to actually discard
    static func optimalDraw(_ hand: [Card]) -> [Card] {
        precondition(hand.count == 5, "Must have 5 cards")

        // For made hands (8-low or better with no pairs/straights/flushes),
        // still return cards in order of what we'd discard if forced to draw
        // The caller will decide whether to actually draw or stand pat

        // Always find and return cards to discard in priority order
        return findCardsToDiscard(hand)
    }

    private static func findCardsToDiscard(_ hand: [Card]) -> [Card] {
        let eval = evaluate(hand)

        switch eval.rank {
        case .pair, .twoPair, .trips, .quads, .fullHouse:
            // Priority: Discard duplicates first, then highest cards
            let values = hand.map { (card: $0, value: deuce7Value($0.rank)) }
            let frequencies = Dictionary(grouping: values, by: { $0.value })

            var toDiscard: [Card] = []

            // First: add all paired cards to discard list
            for (_, cards) in frequencies where cards.count > 1 {
                toDiscard.append(contentsOf: cards.map { $0.card })
            }

            // Then: add remaining cards sorted by value (highest first)
            let sorted = values.sorted(by: { $0.value > $1.value })
            for item in sorted {
                if !toDiscard.contains(item.card) {
                    toDiscard.append(item.card)
                }
            }

            return toDiscard  // Return all 5 cards in priority order

        case .flush, .straight, .straightFlush:
            // Break the flush/straight by discarding high cards (highest first)
            let sorted = hand.sorted(by: { deuce7Value($0.rank) > deuce7Value($1.rank) })
            return sorted  // Return all 5 cards in priority order (highest first)

        case .highCard:
            // Discard highest cards (highest first)
            let sorted = hand.sorted(by: { deuce7Value($0.rank) > deuce7Value($1.rank) })
            return sorted  // Return all 5 cards in priority order (highest first)
        }
    }

    // MARK: - Hand Strength

    /// Returns a normalized strength value (0.0 = worst, 1.0 = best)
    static func handStrength(_ hand: [Card]) -> Double {
        let eval = evaluate(hand)

        // Base strength on rank
        var strength = Double(eval.rank.rawValue) / 8.0

        // Adjust for kickers (lower kickers = better in 2-7)
        let kickerSum = eval.kickers.reduce(0, +)
        let maxKickerSum = 14 + 13 + 12 + 11 + 10  // Worst possible: A-K-Q-J-T
        let minKickerSum = 7 + 5 + 4 + 3 + 2       // Best possible: 7-5-4-3-2

        let kickerStrength = 1.0 - Double(kickerSum - minKickerSum) / Double(maxKickerSum - minKickerSum)

        // Weight rank heavily, kickers moderately
        return (strength * 0.7) + (kickerStrength * 0.3)
    }

    /// Check if this is a "premium" pat hand (8-low or better with no pairs/straights/flushes)
    static func isPremiumPat(_ hand: [Card]) -> Bool {
        let eval = evaluate(hand)
        return eval.rank == .highCard && eval.kickers[0] <= 8
    }

    /// Check if this is the nuts (7-5-4-3-2)
    static func isNuts(_ hand: [Card]) -> Bool {
        let eval = evaluate(hand)
        return eval.rank == .highCard && eval.kickers == [7, 5, 4, 3, 2]
    }
}

// MARK: - Card Extension

extension Card {
    /// Value for 2-7 lowball (Ace=14, King=13, ..., Two=2)
    var deuce7Value: Int {
        switch rank {
        case .ace: return 14
        case .king: return 13
        case .queen: return 12
        case .jack: return 11
        case .ten: return 10
        case .nine: return 9
        case .eight: return 8
        case .seven: return 7
        case .six: return 6
        case .five: return 5
        case .four: return 4
        case .three: return 3
        case .two: return 2
        }
    }
}
