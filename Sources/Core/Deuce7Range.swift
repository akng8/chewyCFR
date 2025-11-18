import Foundation

// MARK: - 2-7 Lowball Range System
// Unlike Hold'em, 2-7 uses 5-card hands, so we categorize by hand strength

struct Deuce7Range {

    // MARK: - Hand Categories

    enum HandCategory: String, CaseIterable, Identifiable {
        case sevenLow = "7-Low (Nuts tier)"
        case eightLow = "8-Low (Premium)"
        case nineLow = "9-Low (Good)"
        case tenLow = "10-Low (Decent)"
        case jackLow = "J-Low (Marginal)"
        case queenLow = "Q-Low (Weak)"
        case kingLow = "K-Low (Very Weak)"
        case aceLow = "A-Low (Terrible)"
        case onePair = "One Pair"
        case twoPair = "Two Pair"
        case trips = "Three of a Kind"
        case straight = "Straight"
        case flush = "Flush"
        case fullHouse = "Full House"
        case quads = "Four of a Kind"
        case straightFlush = "Straight Flush"

        var id: String { rawValue }

        var description: String {
            switch self {
            case .sevenLow: return "Best possible (7-5-4-3-2, 7-6-4-3-2, etc.)"
            case .eightLow: return "Excellent pat hands (8-6-4-3-2, etc.)"
            case .nineLow: return "Good pat hands (9-7-5-4-2, etc.)"
            case .tenLow: return "Decent pat hands (T-8-6-4-2, etc.)"
            case .jackLow: return "Marginal pat hands (J-9-7-5-3, etc.)"
            case .queenLow: return "Weak pat hands (Q-T-8-6-4, etc.)"
            case .kingLow: return "Very weak pat hands"
            case .aceLow: return "Terrible pat hands"
            case .onePair: return "Bad - has a pair"
            case .twoPair: return "Very bad - two pairs"
            case .trips: return "Very bad - three of a kind"
            case .straight: return "Awful - straight"
            case .flush: return "Awful - flush"
            case .fullHouse: return "Terrible - full house"
            case .quads: return "Terrible - quads"
            case .straightFlush: return "Worst possible - straight flush"
            }
        }

        var isPatHand: Bool {
            switch self {
            case .sevenLow, .eightLow, .nineLow, .tenLow, .jackLow, .queenLow, .kingLow, .aceLow:
                return true
            default:
                return false
            }
        }

        var isPremium: Bool {
            switch self {
            case .sevenLow, .eightLow:
                return true
            default:
                return false
            }
        }
    }

    // MARK: - Range Storage

    private(set) var weights: [HandCategory: Float]
    private(set) var preDrawWeights: [Deuce7PreDrawClassId: Float]

    init() {
        // Initialize all categories to 0%
        self.weights = Dictionary(uniqueKeysWithValues: HandCategory.allCases.map { ($0, 0.0) })
        self.preDrawWeights = Dictionary(uniqueKeysWithValues: Deuce7PreDrawClassId.allCases.map { ($0, 0.0) })
    }

    // MARK: - Preset Ranges

    static var tight: Deuce7Range {
        var range = Deuce7Range()
        // Only premium pat hands
        range.weights[.sevenLow] = 1.0
        range.weights[.eightLow] = 1.0
        range.weights[.nineLow] = 0.5
        return range
    }

    static var standard: Deuce7Range {
        var range = Deuce7Range()
        // Good pat hands + some draws
        range.weights[.sevenLow] = 1.0
        range.weights[.eightLow] = 1.0
        range.weights[.nineLow] = 1.0
        range.weights[.tenLow] = 0.7
        range.weights[.jackLow] = 0.3
        range.weights[.onePair] = 0.2  // Some one-pair drawing hands
        return range
    }

    static var wide: Deuce7Range {
        var range = Deuce7Range()
        // All pat hands + many draws
        range.weights[.sevenLow] = 1.0
        range.weights[.eightLow] = 1.0
        range.weights[.nineLow] = 1.0
        range.weights[.tenLow] = 1.0
        range.weights[.jackLow] = 0.8
        range.weights[.queenLow] = 0.5
        range.weights[.kingLow] = 0.3
        range.weights[.onePair] = 0.5
        range.weights[.twoPair] = 0.2
        return range
    }

    static var drawing: Deuce7Range {
        var range = Deuce7Range()
        // Primarily drawing hands (pairs and high cards to draw from)
        range.weights[.nineLow] = 0.3   // Marginal pat hands
        range.weights[.tenLow] = 0.5
        range.weights[.jackLow] = 0.7
        range.weights[.queenLow] = 0.8
        range.weights[.kingLow] = 0.9
        range.weights[.aceLow] = 0.5
        range.weights[.onePair] = 1.0
        range.weights[.twoPair] = 0.7
        return range
    }

    static var patOnly: Deuce7Range {
        var range = Deuce7Range()
        // Only pat hands (no pairs)
        range.weights[.sevenLow] = 1.0
        range.weights[.eightLow] = 1.0
        range.weights[.nineLow] = 1.0
        range.weights[.tenLow] = 1.0
        range.weights[.jackLow] = 1.0
        range.weights[.queenLow] = 1.0
        range.weights[.kingLow] = 1.0
        range.weights[.aceLow] = 1.0
        return range
    }

    static var bluffing: Deuce7Range {
        var range = Deuce7Range()
        // Trash hands for bluffing
        range.weights[.kingLow] = 1.0
        range.weights[.aceLow] = 1.0
        range.weights[.twoPair] = 1.0
        range.weights[.trips] = 1.0
        range.weights[.straight] = 1.0
        range.weights[.flush] = 1.0
        return range
    }

    // MARK: - Accessors

    mutating func setWeight(_ weight: Float, for category: HandCategory) {
        weights[category] = max(0.0, min(1.0, weight))
    }

    func getWeight(for category: HandCategory) -> Float {
        return weights[category] ?? 0.0
    }

    mutating func setCategoryWeight(_ weight: Float, for category: HandCategory) {
        weights[category] = max(0.0, min(1.0, weight))
    }

    mutating func setPreDrawWeight(_ weight: Float, for classId: Deuce7PreDrawClassId) {
        preDrawWeights[classId] = max(0.0, min(1.0, weight))
    }

    func getPreDrawWeight(for classId: Deuce7PreDrawClassId) -> Float {
        return preDrawWeights[classId] ?? 0.0
    }

    // MARK: - Statistics

    var totalCombos: Int {
        // Approximate number of combinations in range
        var total = 0
        for (category, weight) in weights {
            let combosInCategory = estimatedCombos(for: category)
            total += Int(Float(combosInCategory) * weight)
        }
        return total
    }

    var totalHandsInDeck: Int {
        // C(52, 5) = 2,598,960 total 5-card hands
        return 2_598_960
    }

    var rangePercentage: Float {
        return Float(totalCombos) / Float(totalHandsInDeck) * 100.0
    }

    private func estimatedCombos(for category: HandCategory) -> Int {
        // Rough estimates of how many 5-card combinations fall into each category
        switch category {
        case .sevenLow:
            return 120  // Very rare - only a few 7-lows
        case .eightLow:
            return 800  // Rare but more common than 7-low
        case .nineLow:
            return 3_000
        case .tenLow:
            return 8_000
        case .jackLow:
            return 18_000
        case .queenLow:
            return 35_000
        case .kingLow:
            return 60_000
        case .aceLow:
            return 50_000
        case .onePair:
            return 1_098_240  // C(13,1) * C(4,2) * C(12,3) * 4^3
        case .twoPair:
            return 123_552    // C(13,2) * C(4,2)^2 * C(11,1) * 4
        case .trips:
            return 54_912     // C(13,1) * C(4,3) * C(12,2) * 4^2
        case .straight:
            return 10_200     // 10 types * 1020 combos
        case .flush:
            return 5_108      // 4 suits * 1277 combos (minus straight flushes)
        case .fullHouse:
            return 3_744      // C(13,1) * C(4,3) * C(12,1) * C(4,2)
        case .quads:
            return 624        // C(13,1) * C(4,4) * C(12,1) * 4
        case .straightFlush:
            return 40         // 10 types * 4 suits
        }
    }

    // MARK: - Hand Classification

    static func classify(_ hand: [Card]) -> HandCategory {
        let eval = Deuce7HandEvaluator.evaluate(hand)

        switch eval.rank {
        case .straightFlush:
            return .straightFlush
        case .quads:
            return .quads
        case .fullHouse:
            return .fullHouse
        case .flush:
            return .flush
        case .straight:
            return .straight
        case .trips:
            return .trips
        case .twoPair:
            return .twoPair
        case .pair:
            return .onePair
        case .highCard:
            // Classify by highest card
            let highCard = eval.kickers[0]
            switch highCard {
            case 7:
                return .sevenLow
            case 8:
                return .eightLow
            case 9:
                return .nineLow
            case 10:
                return .tenLow
            case 11:
                return .jackLow
            case 12:
                return .queenLow
            case 13:
                return .kingLow
            case 14:
                return .aceLow
            default:
                return .sevenLow  // Shouldn't happen
            }
        }
    }

    // MARK: - Hand Generation

    /// Generate a random hand from this range
    func sampleHand(excludeCards: Set<Card> = []) -> [Card]? {
        // Weighted random selection of category
        let totalWeight = weights.values.reduce(0, +)
        guard totalWeight > 0 else { return nil }

        var random = Float.random(in: 0..<totalWeight)
        var selectedCategory: HandCategory?

        for (category, weight) in weights {
            random -= weight
            if random <= 0 {
                selectedCategory = category
                break
            }
        }

        guard let category = selectedCategory else { return nil }

        // Generate a hand in this category
        return generateHandInCategory(category, excludeCards: excludeCards)
    }

    private func generateHandInCategory(_ category: HandCategory, excludeCards: Set<Card>) -> [Card]? {
        // Try multiple times to generate a valid hand
        for _ in 0..<100 {
            let deck = Card.allCards.filter { !excludeCards.contains($0) }
            guard deck.count >= 5 else { return nil }

            let hand = Array(deck.shuffled().prefix(5))

            if Deuce7Range.classify(hand) == category {
                return hand
            }
        }

        // If we can't generate exact category, return any hand not in excludeCards
        let deck = Card.allCards.filter { !excludeCards.contains($0) }
        guard deck.count >= 5 else { return nil }
        return Array(deck.shuffled().prefix(5))
    }
}

// MARK: - Preset Range Names

extension Deuce7Range {
    static let presetNames: [String] = [
        "Tight (Premium Pats)",
        "Standard (Good Pats)",
        "Wide (All Pats + Draws)",
        "Drawing Hands",
        "Pat Hands Only",
        "Bluffing Range"
    ]

    static func preset(named name: String) -> Deuce7Range {
        switch name {
        case "Tight (Premium Pats)":
            return .tight
        case "Standard (Good Pats)":
            return .standard
        case "Wide (All Pats + Draws)":
            return .wide
        case "Drawing Hands":
            return .drawing
        case "Pat Hands Only":
            return .patOnly
        case "Bluffing Range":
            return .bluffing
        default:
            return .standard
        }
    }
}
