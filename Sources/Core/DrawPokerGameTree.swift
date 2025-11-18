import Foundation
import Metal

// MARK: - Draw Poker Game Tree
// Handles the unique structure of draw poker:
// 1. Initial betting round
// 2. Draw phase (discard and replace cards)
// 3. Final betting round
// 4. Showdown

class DrawPokerGameTree {

    // MARK: - Node Types

    enum NodeType {
        case root
        case betting(round: Int)  // 1 = pre-draw, 2 = post-draw
        case draw
        case showdown
    }

    struct GameNode {
        let type: NodeType
        let player: PlayerPosition
        let potSize: Float
        let effectiveStack: Float
        let history: [Action]
        let drawActions: [[Card]]  // Cards discarded by each player

        enum PlayerPosition {
            case player1  // OOP
            case player2  // IP
            case none     // Showdown
        }

        enum Action: Equatable {
            case fold
            case check
            case call
            case bet(amount: Float)
            case raise(amount: Float)
            case draw(cards: [Card])  // Cards to discard
            case standPat              // Draw 0 cards
        }
    }

    // MARK: - Properties

    private let initialPot: Float
    private let effectiveStack: Float
    private let betSizes: [Float]  // As fractions of pot
    private let allowRaises: Bool

    private var deck: [Card]
    private var dealtCards: Set<Card>

    // MARK: - Initialization

    init(initialPot: Float, effectiveStack: Float, betSizes: [Float] = [0.5, 1.0, 1.5], allowRaises: Bool = true) {
        self.initialPot = initialPot
        self.effectiveStack = effectiveStack
        self.betSizes = betSizes
        self.allowRaises = allowRaises

        self.deck = Card.allCards
        self.dealtCards = []
    }

    // MARK: - Tree Building

    func buildTree(oopHand: [Card], ipHand: [Card]) -> [GameNode] {
        dealtCards = Set(oopHand + ipHand)

        var nodes: [GameNode] = []

        // Root node - pre-draw betting
        let root = GameNode(
            type: .betting(round: 1),
            player: .player1,
            potSize: initialPot,
            effectiveStack: effectiveStack,
            history: [],
            drawActions: []
        )

        nodes.append(root)

        // Explore pre-draw betting actions
        exploreBettingActions(from: root, nodes: &nodes, round: 1)

        return nodes
    }

    private func exploreBettingActions(from node: GameNode, nodes: inout [GameNode], round: Int) {
        // Determine available actions
        let actions = getAvailableActions(for: node)

        for action in actions {
            var newHistory = node.history
            newHistory.append(action)

            switch action {
            case .fold:
                // Game ends, opponent wins
                continue

            case .check:
                // If both players checked, move to next phase
                if node.history.last == .check {
                    if round == 1 {
                        // Move to draw phase
                        let drawNode = GameNode(
                            type: .draw,
                            player: .player1,
                            potSize: node.potSize,
                            effectiveStack: node.effectiveStack,
                            history: newHistory,
                            drawActions: []
                        )
                        nodes.append(drawNode)
                    } else {
                        // Move to showdown
                        let showdownNode = GameNode(
                            type: .showdown,
                            player: .none,
                            potSize: node.potSize,
                            effectiveStack: node.effectiveStack,
                            history: newHistory,
                            drawActions: node.drawActions
                        )
                        nodes.append(showdownNode)
                    }
                } else {
                    // Opponent to act
                    let nextNode = GameNode(
                        type: .betting(round: round),
                        player: node.player == .player1 ? .player2 : .player1,
                        potSize: node.potSize,
                        effectiveStack: node.effectiveStack,
                        history: newHistory,
                        drawActions: node.drawActions
                    )
                    nodes.append(nextNode)
                }

            case .call:
                // Call closes the round
                if round == 1 {
                    // Move to draw
                    let drawNode = GameNode(
                        type: .draw,
                        player: .player1,
                        potSize: node.potSize,
                        effectiveStack: node.effectiveStack,
                        history: newHistory,
                        drawActions: []
                    )
                    nodes.append(drawNode)
                } else {
                    // Move to showdown
                    let showdownNode = GameNode(
                        type: .showdown,
                        player: .none,
                        potSize: node.potSize,
                        effectiveStack: node.effectiveStack,
                        history: newHistory,
                        drawActions: node.drawActions
                    )
                    nodes.append(showdownNode)
                }

            case .bet(let amount):
                // Opponent to act with bet facing
                let nextNode = GameNode(
                    type: .betting(round: round),
                    player: node.player == .player1 ? .player2 : .player1,
                    potSize: node.potSize + amount,
                    effectiveStack: node.effectiveStack - amount,
                    history: newHistory,
                    drawActions: node.drawActions
                )
                nodes.append(nextNode)

            case .raise(let amount):
                if allowRaises {
                    let nextNode = GameNode(
                        type: .betting(round: round),
                        player: node.player == .player1 ? .player2 : .player1,
                        potSize: node.potSize + amount,
                        effectiveStack: node.effectiveStack - amount,
                        history: newHistory,
                        drawActions: node.drawActions
                    )
                    nodes.append(nextNode)
                }

            case .draw(let cards):
                // Handle draw action
                continue

            case .standPat:
                // Handle stand pat
                continue
            }
        }
    }

    private func getAvailableActions(for node: GameNode) -> [GameNode.Action] {
        switch node.type {
        case .betting(let round):
            // Check if there's a bet facing
            let isFacingBet = node.history.contains { action in
                if case .bet = action { return true }
                if case .raise = action { return true }
                return false
            }

            if isFacingBet {
                // Can fold, call, or raise
                var actions: [GameNode.Action] = [.fold, .call]
                if allowRaises {
                    for betSize in betSizes {
                        let raiseAmount = node.potSize * betSize
                        if raiseAmount <= node.effectiveStack {
                            actions.append(.raise(amount: raiseAmount))
                        }
                    }
                }
                return actions
            } else {
                // Can check or bet
                var actions: [GameNode.Action] = [.check]
                for betSize in betSizes {
                    let betAmount = node.potSize * betSize
                    if betAmount <= node.effectiveStack {
                        actions.append(.bet(amount: betAmount))
                    }
                }
                return actions
            }

        case .draw:
            // For simplicity, we'll abstract draw actions
            // In a full implementation, this would explore all possible draws
            return [.standPat, .draw(cards: [])]  // Placeholder

        case .showdown, .root:
            return []
        }
    }

    // MARK: - Equity Calculation

    func calculateEquity(hand1: [Card], hand2: [Card], draws1: [Card] = [], draws2: [Card] = []) -> Double {
        let eval1 = Deuce7HandEvaluator.evaluate(hand1)
        let eval2 = Deuce7HandEvaluator.evaluate(hand2)

        if eval1 < eval2 {
            return 0.0  // Hand1 loses
        } else if eval1 > eval2 {
            return 1.0  // Hand1 wins
        } else {
            return 0.5  // Tie
        }
    }

    /// Monte Carlo simulation for draw equity
    func simulateDrawEquity(hand: [Card], discards: [Card], opponentHand: [Card], opponentDiscards: [Card], simulations: Int = 10000) -> Double {
        var wins = 0
        var ties = 0

        let availableCards = deck.filter { !dealtCards.contains($0) }

        for _ in 0..<simulations {
            // Simulate draws
            var newHand = hand.filter { !discards.contains($0) }
            var newOppHand = opponentHand.filter { !opponentDiscards.contains($0) }

            // Deal replacement cards
            var shuffled = availableCards.shuffled()

            // Player 1 draws
            for _ in 0..<discards.count {
                if let card = shuffled.popLast() {
                    newHand.append(card)
                }
            }

            // Player 2 draws
            for _ in 0..<opponentDiscards.count {
                if let card = shuffled.popLast() {
                    newOppHand.append(card)
                }
            }

            // Evaluate
            let eval1 = Deuce7HandEvaluator.evaluate(newHand)
            let eval2 = Deuce7HandEvaluator.evaluate(newOppHand)

            if eval1 > eval2 {
                wins += 1
            } else if eval1 == eval2 {
                ties += 1
            }
        }

        return (Double(wins) + Double(ties) * 0.5) / Double(simulations)
    }
}

// MARK: - Draw Strategy Helper

struct DrawStrategy {
    /// Recommended number of cards to draw based on hand strength
    static func recommendedDraw(_ hand: [Card]) -> Int {
        let eval = Deuce7HandEvaluator.evaluate(hand)

        switch eval.rank {
        case .straightFlush, .flush, .straight, .quads, .fullHouse:
            return 3  // Draw 3 to break the made hand

        case .trips:
            return 3  // Draw all trips

        case .twoPair:
            return 3  // Draw both pairs

        case .pair:
            return 2  // Draw the pair

        case .highCard:
            // Count cards 8 or higher
            let highCards = hand.filter { $0.deuce7Value > 7 }.count
            if eval.kickers[0] <= 7 {
                return 0  // Pat with 7-low or better
            } else if eval.kickers[0] == 8 {
                return 1  // Draw one to improve 8-low
            } else {
                return min(highCards, 3)  // Draw high cards
            }
        }
    }

    /// Generate all reasonable draw actions (0, 1, 2, or 3 cards)
    static func possibleDraws(_ hand: [Card]) -> [[Card]] {
        var draws: [[Card]] = [[]]  // Stand pat

        // 1-card draws
        for i in 0..<5 {
            draws.append([hand[i]])
        }

        // 2-card draws (high cards)
        let sorted = hand.sorted(by: { $0.deuce7Value > $1.deuce7Value })
        if sorted.count >= 2 {
            draws.append(Array(sorted.prefix(2)))
        }

        // 3-card draws (highest 3)
        if sorted.count >= 3 {
            draws.append(Array(sorted.prefix(3)))
        }

        return draws
    }
}
