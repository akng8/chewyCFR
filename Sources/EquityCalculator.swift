import Metal
import Foundation

// MARK: - Equity Calculator

class EquityCalculator {
    let device: MTLDevice
    let commandQueue: MTLCommandQueue

    init?(device: MTLDevice, commandQueue: MTLCommandQueue) {
        self.device = device
        self.commandQueue = commandQueue
    }

    // MARK: - Hand Evaluation

    /// Evaluate poker hand strength (0-9 scale)
    func evaluateHand(_ cards: [Card]) -> HandRank {
        guard cards.count >= 5 else { return HandRank(rank: 0, value: 0) }

        // Take best 5 cards from available cards
        let sortedCards = cards.sorted { $0.rank.rawValue > $1.rank.rawValue }

        // Check for flush
        let suitCounts = Dictionary(grouping: cards, by: { $0.suit })
        let hasFlush = suitCounts.values.contains { $0.count >= 5 }

        // Check for straight
        let ranks = Set(sortedCards.map { $0.rank.rawValue })
        let hasStraight = checkStraight(ranks: ranks)

        // Count pairs, trips, quads
        let rankCounts = Dictionary(grouping: sortedCards, by: { $0.rank })
        let counts = rankCounts.values.map { $0.count }.sorted(by: >)

        // Determine hand rank
        if hasFlush && hasStraight {
            return HandRank(rank: 8, value: sortedCards[0].rank.rawValue) // Straight Flush
        } else if counts.starts(with: [4]) {
            return HandRank(rank: 7, value: getValue(from: rankCounts, counts: [4])) // Four of a Kind
        } else if counts.starts(with: [3, 2]) {
            return HandRank(rank: 6, value: getValue(from: rankCounts, counts: [3, 2])) // Full House
        } else if hasFlush {
            return HandRank(rank: 5, value: sortedCards[0].rank.rawValue) // Flush
        } else if hasStraight {
            return HandRank(rank: 4, value: sortedCards[0].rank.rawValue) // Straight
        } else if counts.starts(with: [3]) {
            return HandRank(rank: 3, value: getValue(from: rankCounts, counts: [3])) // Three of a Kind
        } else if counts.starts(with: [2, 2]) {
            return HandRank(rank: 2, value: getValue(from: rankCounts, counts: [2, 2])) // Two Pair
        } else if counts.starts(with: [2]) {
            return HandRank(rank: 1, value: getValue(from: rankCounts, counts: [2])) // Pair
        } else {
            return HandRank(rank: 0, value: sortedCards[0].rank.rawValue) // High Card
        }
    }

    private func checkStraight(ranks: Set<Int>) -> Bool {
        if ranks.count < 5 { return false }

        let sortedRanks = ranks.sorted()

        // Check for regular straight
        for i in 0...(sortedRanks.count - 5) {
            if sortedRanks[i+4] - sortedRanks[i] == 4 {
                return true
            }
        }

        // Check for wheel (A-2-3-4-5)
        if ranks.contains(12) && ranks.contains(0) && ranks.contains(1) &&
           ranks.contains(2) && ranks.contains(3) {
            return true
        }

        return false
    }

    private func getValue(from rankCounts: [Card.Rank: [Card]], counts: [Int]) -> Int {
        var value = 0
        for (rank, cards) in rankCounts {
            if counts.contains(cards.count) {
                value = max(value, rank.rawValue)
            }
        }
        return value
    }

    // MARK: - Equity Calculation

    /// Calculate equity for hand1 vs hand2 given board
    func calculateEquity(
        hand1: (Card, Card),
        hand2: (Card, Card),
        board: [Card]
    ) -> Float {
        let deadCards = Set([hand1.0, hand1.1, hand2.0, hand2.1] + board)
        let deck = Card.allCards.filter { !deadCards.contains($0) }

        let cardsNeeded = 5 - board.count

        if cardsNeeded == 0 {
            // Board complete, just evaluate
            let hand1Cards = [hand1.0, hand1.1] + board
            let hand2Cards = [hand2.0, hand2.1] + board

            let rank1 = evaluateHand(hand1Cards)
            let rank2 = evaluateHand(hand2Cards)

            if rank1 > rank2 {
                return 1.0
            } else if rank1 < rank2 {
                return 0.0
            } else {
                return 0.5
            }
        }

        // Enumerate all possible runouts (for small number of cards)
        if cardsNeeded <= 2 {
            return calculateExactEquity(
                hand1: hand1,
                hand2: hand2,
                board: board,
                deck: deck,
                cardsNeeded: cardsNeeded
            )
        } else {
            // Use Monte Carlo for larger runouts
            return calculateMonteCarloEquity(
                hand1: hand1,
                hand2: hand2,
                board: board,
                deck: deck,
                cardsNeeded: cardsNeeded,
                trials: 10000
            )
        }
    }

    private func calculateExactEquity(
        hand1: (Card, Card),
        hand2: (Card, Card),
        board: [Card],
        deck: [Card],
        cardsNeeded: Int
    ) -> Float {
        var wins = 0
        var ties = 0
        var total = 0

        // Generate all combinations
        enumerateCombinations(
            deck: deck,
            k: cardsNeeded,
            current: [],
            start: 0
        ) { runout in
            let finalBoard = board + runout
            let hand1Cards = [hand1.0, hand1.1] + finalBoard
            let hand2Cards = [hand2.0, hand2.1] + finalBoard

            let rank1 = self.evaluateHand(hand1Cards)
            let rank2 = self.evaluateHand(hand2Cards)

            if rank1 > rank2 {
                wins += 1
            } else if rank1 == rank2 {
                ties += 1
            }

            total += 1
        }

        return Float(wins) / Float(total) + Float(ties) / Float(total) * 0.5
    }

    private func enumerateCombinations(
        deck: [Card],
        k: Int,
        current: [Card],
        start: Int,
        handler: ([Card]) -> Void
    ) {
        if current.count == k {
            handler(current)
            return
        }

        for i in start..<deck.count {
            var newCurrent = current
            newCurrent.append(deck[i])
            enumerateCombinations(
                deck: deck,
                k: k,
                current: newCurrent,
                start: i + 1,
                handler: handler
            )
        }
    }

    private func calculateMonteCarloEquity(
        hand1: (Card, Card),
        hand2: (Card, Card),
        board: [Card],
        deck: [Card],
        cardsNeeded: Int,
        trials: Int
    ) -> Float {
        var wins = 0
        var ties = 0

        for _ in 0..<trials {
            let runout = deck.shuffled().prefix(cardsNeeded)
            let finalBoard = board + Array(runout)

            let hand1Cards = [hand1.0, hand1.1] + finalBoard
            let hand2Cards = [hand2.0, hand2.1] + finalBoard

            let rank1 = evaluateHand(hand1Cards)
            let rank2 = evaluateHand(hand2Cards)

            if rank1 > rank2 {
                wins += 1
            } else if rank1 == rank2 {
                ties += 1
            }
        }

        return Float(wins) / Float(trials) + Float(ties) / Float(trials) * 0.5
    }

    // MARK: - Range vs Range

    /// Calculate equity for a hand vs a range
    func calculateEquityVsRange(
        hand: (Card, Card),
        vsRange: Range,
        board: [Card],
        trials: Int = 1000
    ) -> Float {
        let deadCards = Set([hand.0, hand.1] + board)
        var totalEquity: Float = 0.0
        var totalWeight: Float = 0.0

        // Sample hands from the range
        for handType in HandType.allHandTypes {
            let weight = vsRange.getWeight(for: handType)
            guard weight > 0 else { continue }

            let combos = handType.getCombinations(excluding: deadCards)
            guard !combos.isEmpty else { continue }

            // Sample from this hand type
            let samplesToTake = max(1, min(combos.count, trials / 100))

            for _ in 0..<samplesToTake {
                if let villainHand = combos.randomElement() {
                    let equity = calculateEquity(
                        hand1: hand,
                        hand2: villainHand,
                        board: board
                    )
                    totalEquity += equity * weight
                    totalWeight += weight
                }
            }
        }

        return totalWeight > 0 ? totalEquity / totalWeight : 0.5
    }
}

// MARK: - Hand Rank

struct HandRank: Comparable {
    let rank: Int  // 0=High Card, 1=Pair, ..., 8=Straight Flush
    let value: Int // Tiebreaker value

    static func < (lhs: HandRank, rhs: HandRank) -> Bool {
        if lhs.rank != rhs.rank {
            return lhs.rank < rhs.rank
        }
        return lhs.value < rhs.value
    }
}
