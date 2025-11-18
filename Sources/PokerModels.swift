import Foundation
import SwiftUI

// MARK: - Card Model

public struct Card: Hashable, Codable, Identifiable {
    public let rank: Rank
    public let suit: Suit

    public init(rank: Rank, suit: Suit) {
        self.rank = rank
        self.suit = suit
    }

    public var id: Int {
        rank.rawValue * 4 + suit.rawValue
    }

    public enum Rank: Int, CaseIterable, Codable {
        case two = 0, three, four, five, six, seven, eight, nine, ten
        case jack, queen, king, ace

        public var symbol: String {
            switch self {
            case .two: return "2"
            case .three: return "3"
            case .four: return "4"
            case .five: return "5"
            case .six: return "6"
            case .seven: return "7"
            case .eight: return "8"
            case .nine: return "9"
            case .ten: return "T"
            case .jack: return "J"
            case .queen: return "Q"
            case .king: return "K"
            case .ace: return "A"
            }
        }

        var value: Int {
            rawValue + 2
        }
    }

    public enum Suit: Int, CaseIterable, Codable {
        case clubs = 0, diamonds, hearts, spades

        public var symbol: String {
            switch self {
            case .clubs: return "♣"
            case .diamonds: return "♦"
            case .hearts: return "♥"
            case .spades: return "♠"
            }
        }

        @available(macOS 13.0, *)
        var color: Color {
            switch self {
            case .hearts, .diamonds: return .red
            case .clubs, .spades: return .black
            }
        }
    }

    var notation: String {
        "\(rank.symbol)\(suit.symbol)"
    }

    static var allCards: [Card] {
        var cards: [Card] = []
        for suit in Suit.allCases {
            for rank in Rank.allCases {
                cards.append(Card(rank: rank, suit: suit))
            }
        }
        return cards
    }
}

// MARK: - Hand Type

struct HandType: Hashable, Codable, Identifiable {
    let rank1: Card.Rank
    let rank2: Card.Rank
    let category: Category

    var id: String {
        notation
    }

    enum Category: String, Codable {
        case pair
        case suited
        case offsuit
    }

    var notation: String {
        let r1 = max(rank1, rank2)
        let r2 = min(rank1, rank2)

        if category == .pair {
            return "\(r1.symbol)\(r1.symbol)"
        } else {
            let suffix = category == .suited ? "s" : "o"
            return "\(r1.symbol)\(r2.symbol)\(suffix)"
        }
    }

    var combos: Int {
        switch category {
        case .pair: return 6
        case .suited: return 4
        case .offsuit: return 12
        }
    }

    // All 169 possible hand types
    static var allHandTypes: [HandType] {
        var types: [HandType] = []

        // Pairs (13 types)
        for rank in Card.Rank.allCases {
            types.append(HandType(rank1: rank, rank2: rank, category: .pair))
        }

        // Non-pairs (156 types)
        for (i, rank1) in Card.Rank.allCases.enumerated() {
            for rank2 in Card.Rank.allCases.dropFirst(i + 1) {
                types.append(HandType(rank1: rank1, rank2: rank2, category: .suited))
                types.append(HandType(rank1: rank1, rank2: rank2, category: .offsuit))
            }
        }

        return types
    }

    // Get actual card combinations for this hand type
    func getCombinations(excluding: Set<Card> = []) -> [(Card, Card)] {
        var combos: [(Card, Card)] = []

        if category == .pair {
            let cards = Card.Suit.allCases.map { Card(rank: rank1, suit: $0) }
                .filter { !excluding.contains($0) }

            for i in 0..<cards.count {
                for j in (i+1)..<cards.count {
                    combos.append((cards[i], cards[j]))
                }
            }
        } else {
            let cards1 = Card.Suit.allCases.map { Card(rank: rank1, suit: $0) }
                .filter { !excluding.contains($0) }
            let cards2 = Card.Suit.allCases.map { Card(rank: rank2, suit: $0) }
                .filter { !excluding.contains($0) }

            for c1 in cards1 {
                for c2 in cards2 {
                    if category == .suited && c1.suit == c2.suit {
                        combos.append((c1, c2))
                    } else if category == .offsuit && c1.suit != c2.suit {
                        combos.append((c1, c2))
                    }
                }
            }
        }

        return combos
    }
}

extension Card.Rank: Comparable {
    public static func < (lhs: Card.Rank, rhs: Card.Rank) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

// MARK: - Range

struct Range: Codable {
    private var weights: [String: Float] = [:]

    mutating func setWeight(_ weight: Float, for handType: HandType) {
        weights[handType.notation] = weight
    }

    func getWeight(for handType: HandType) -> Float {
        weights[handType.notation] ?? 0.0
    }

    mutating func toggle(_ handType: HandType) {
        let current = getWeight(for: handType)
        setWeight(current > 0 ? 0 : 1, for: handType)
    }

    mutating func clear() {
        weights.removeAll()
    }

    mutating func selectAll() {
        for handType in HandType.allHandTypes {
            weights[handType.notation] = 1.0
        }
    }

    var totalCombos: Int {
        var total = 0
        for handType in HandType.allHandTypes {
            let weight = getWeight(for: handType)
            if weight > 0 {
                total += Int(Float(handType.combos) * weight)
            }
        }
        return total
    }

    var percentage: Float {
        Float(totalCombos) / 1326.0 * 100.0
    }

    // Preset ranges
    enum Preset {
        case top15
        case top25
        case calling
        case threeBet
        case top50
        case broadwayPlus

        func build() -> Range {
            var range = Range()

            switch self {
            case .top15:
                // Roughly top 15%: TT+, AJs+, AQo+, KQs
                let hands = ["AA", "KK", "QQ", "JJ", "TT",
                            "AKs", "AQs", "AJs", "AKo", "AQo", "KQs"]
                for notation in hands {
                    if let ht = findHandType(notation) {
                        range.setWeight(1.0, for: ht)
                    }
                }

            case .top25:
                // Top 25%: 77+, A9s+, ATo+, KTs+, QTs+, JTs, KJo+, QJo+
                let pairs = ["AA", "KK", "QQ", "JJ", "TT", "99", "88", "77"]
                let suited = ["AKs", "AQs", "AJs", "ATs", "A9s",
                             "KQs", "KJs", "KTs", "QJs", "QTs", "JTs"]
                let offsuit = ["AKo", "AQo", "AJo", "ATo", "KQo", "KJo", "QJo"]

                for notation in pairs + suited + offsuit {
                    if let ht = findHandType(notation) {
                        range.setWeight(1.0, for: ht)
                    }
                }

            case .top50:
                // Roughly top 50% - much wider
                for handType in HandType.allHandTypes {
                    // Add all pairs
                    if handType.category == .pair {
                        range.setWeight(1.0, for: handType)
                    }
                    // Add broadway cards
                    else if handType.rank1 >= .jack && handType.rank2 >= .ten {
                        range.setWeight(1.0, for: handType)
                    }
                    // Add suited aces
                    else if handType.rank1 == .ace && handType.category == .suited {
                        range.setWeight(1.0, for: handType)
                    }
                    // Add some suited connectors
                    else if handType.category == .suited &&
                            abs(handType.rank1.rawValue - handType.rank2.rawValue) <= 2 &&
                            handType.rank1 >= .six {
                        range.setWeight(1.0, for: handType)
                    }
                }

            case .calling:
                // Calling range: pairs, suited connectors, some broadway
                for handType in HandType.allHandTypes {
                    if handType.category == .pair && handType.rank1 <= .nine {
                        range.setWeight(1.0, for: handType)
                    } else if handType.category == .suited &&
                              abs(handType.rank1.rawValue - handType.rank2.rawValue) <= 1 {
                        range.setWeight(0.8, for: handType)
                    }
                }

            case .threeBet:
                // 3-bet range: strong hands
                let hands = ["AA", "KK", "QQ", "JJ", "TT",
                            "AKs", "AQs", "AKo", "KQs"]
                for notation in hands {
                    if let ht = findHandType(notation) {
                        range.setWeight(1.0, for: ht)
                    }
                }

                // Add some bluffs
                let bluffs = ["A5s", "A4s", "A3s", "A2s"]
                for notation in bluffs {
                    if let ht = findHandType(notation) {
                        range.setWeight(0.5, for: ht)
                    }
                }

            case .broadwayPlus:
                // All broadway (T+) combinations plus pairs
                for handType in HandType.allHandTypes {
                    if handType.category == .pair {
                        range.setWeight(1.0, for: handType)
                    } else if handType.rank1 >= .ten && handType.rank2 >= .ten {
                        range.setWeight(1.0, for: handType)
                    }
                }
            }

            return range
        }

        private func findHandType(_ notation: String) -> HandType? {
            HandType.allHandTypes.first { $0.notation == notation }
        }
    }

    mutating func loadPreset(_ preset: Preset) {
        self = preset.build()
    }
}

// MARK: - Action Types

enum ActionType: String, CaseIterable, Codable, Identifiable {
    case fold
    case check
    case call
    case bet
    case raise

    var id: String { rawValue }

    var name: String {
        rawValue.capitalized
    }

    @available(macOS 13.0, *)
    var color: Color {
        switch self {
        case .fold: return .red
        case .check: return .blue
        case .call: return .green
        case .bet: return .orange
        case .raise: return .purple
        }
    }
}

struct Action: Hashable, Codable {
    let type: ActionType
    let size: Float?

    var description: String {
        if let size = size {
            return "\(type.name) \(String(format: "%.1f", size * 100))%"
        }
        return type.name
    }
}
