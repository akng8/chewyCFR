import Foundation

// MARK: - Game Tree

enum NodeType {
    case terminal(payoffs: [Float])
    case chance(cards: [Card])
    case player(playerId: Int, actions: [Action])
}

class GameNode {
    let nodeType: NodeType
    let infoSetId: Int
    var children: [GameNode]

    // For efficient GPU processing
    var regretOffset: Int = 0
    var strategyOffset: Int = 0

    init(nodeType: NodeType, infoSetId: Int, children: [GameNode] = []) {
        self.nodeType = nodeType
        self.infoSetId = infoSetId
        self.children = children
    }

    var isTerminal: Bool {
        if case .terminal = nodeType {
            return true
        }
        return false
    }

    var isChance: Bool {
        if case .chance = nodeType {
            return true
        }
        return false
    }

    func getActions() -> [Action] {
        if case .player(_, let actions) = nodeType {
            return actions
        }
        return []
    }
}

// MARK: - Info Set

struct InfoSet {
    let id: Int
    let playerPosition: Int
    let board: [Card]
    let history: [Action]
    let pot: Float
    let actions: [Action]

    var numActions: Int {
        actions.count
    }
}

// MARK: - Game Tree Builder

class GameTree {
    var root: GameNode
    var infoSets: [InfoSet] = []
    private var infoSetCounter = 0

    init(root: GameNode) {
        self.root = root
    }

    /// Build a simplified game tree for postflop play
    func buildPostflopTree(
        board: [Card],
        oopRange: Range,
        ipRange: Range,
        bettingTree: BettingTree
    ) -> GameTree {
        infoSets.removeAll()
        infoSetCounter = 0

        // Create root node (OOP acts first)
        let rootActions = bettingTree.getRootActions()
        root = GameNode(
            nodeType: .player(playerId: 0, actions: rootActions),
            infoSetId: createInfoSet(
                playerPosition: 0,
                board: board,
                history: [],
                pot: bettingTree.potSize,
                actions: rootActions
            )
        )

        // Build tree recursively
        buildNode(
            node: root,
            board: board,
            history: [],
            pot: bettingTree.potSize,
            toAct: 0,
            bettingTree: bettingTree,
            street: .flop
        )

        return self
    }

    private func buildNode(
        node: GameNode,
        board: [Card],
        history: [Action],
        pot: Float,
        toAct: Int,
        bettingTree: BettingTree,
        street: Street
    ) {
        guard history.count < 20 else { return } // Prevent infinite recursion

        // Get available actions
        let actions = bettingTree.getActions(
            street: street,
            history: history,
            pot: pot
        )

        // Create child nodes for each action
        for action in actions {
            var newHistory = history
            newHistory.append(action)
            var newPot = pot

            // Check if terminal
            if action.type == .fold {
                // Folder loses pot
                let payoff: Float = toAct == 0 ? -pot : pot
                let terminalNode = GameNode(
                    nodeType: .terminal(payoffs: [payoff, -payoff]),
                    infoSetId: -1
                )
                node.children.append(terminalNode)
                continue
            }

            // Update pot
            if let size = action.size {
                newPot += size * pot
            }

            // Check if action closes the betting round
            let roundClosed = bettingTree.isRoundClosed(history: newHistory, street: street)

            if roundClosed {
                // Move to next street or showdown
                if board.count >= 5 || street == .river {
                    // Showdown
                    let terminalNode = GameNode(
                        nodeType: .terminal(payoffs: [0, 0]), // Placeholder
                        infoSetId: -1
                    )
                    node.children.append(terminalNode)
                } else {
                    // Chance node for next card
                    let chanceNode = GameNode(
                        nodeType: .chance(cards: []),
                        infoSetId: -1
                    )
                    node.children.append(chanceNode)

                    // Continue building on next street
                    let nextStreet = street.next()
                    let nextActions = bettingTree.getRootActions()
                    let playerNode = GameNode(
                        nodeType: .player(playerId: 0, actions: nextActions),
                        infoSetId: createInfoSet(
                            playerPosition: 0,
                            board: board,
                            history: [],
                            pot: newPot,
                            actions: nextActions
                        )
                    )
                    chanceNode.children.append(playerNode)

                    buildNode(
                        node: playerNode,
                        board: board,
                        history: [],
                        pot: newPot,
                        toAct: 0,
                        bettingTree: bettingTree,
                        street: nextStreet
                    )
                }
            } else {
                // Next player to act
                let nextToAct = 1 - toAct
                let nextActions = bettingTree.getActions(
                    street: street,
                    history: newHistory,
                    pot: newPot
                )

                let playerNode = GameNode(
                    nodeType: .player(playerId: nextToAct, actions: nextActions),
                    infoSetId: createInfoSet(
                        playerPosition: nextToAct,
                        board: board,
                        history: newHistory,
                        pot: newPot,
                        actions: nextActions
                    )
                )
                node.children.append(playerNode)

                buildNode(
                    node: playerNode,
                    board: board,
                    history: newHistory,
                    pot: newPot,
                    toAct: nextToAct,
                    bettingTree: bettingTree,
                    street: street
                )
            }
        }
    }

    private func createInfoSet(
        playerPosition: Int,
        board: [Card],
        history: [Action],
        pot: Float,
        actions: [Action]
    ) -> Int {
        let id = infoSetCounter
        infoSetCounter += 1

        infoSets.append(InfoSet(
            id: id,
            playerPosition: playerPosition,
            board: board,
            history: history,
            pot: pot,
            actions: actions
        ))

        return id
    }

    func getInfoSets() -> [InfoSet] {
        return infoSets
    }

    func totalInfoSets() -> Int {
        return infoSets.count
    }
}

// MARK: - Streets

enum Street {
    case flop
    case turn
    case river

    func next() -> Street {
        switch self {
        case .flop: return .turn
        case .turn: return .river
        case .river: return .river
        }
    }
}

// MARK: - Betting Tree

struct BettingTree {
    let potSize: Float
    let effectiveStack: Float
    let betSizes: [Street: [Float]]
    let raiseSizes: [Street: [Float]]
    let allowRaises: Bool

    init(
        potSize: Float = 10.0,
        effectiveStack: Float = 100.0,
        betSizes: [Street: [Float]]? = nil,
        raiseSizes: [Street: [Float]]? = nil,
        allowRaises: Bool = true
    ) {
        self.potSize = potSize
        self.effectiveStack = effectiveStack
        self.betSizes = betSizes ?? [
            .flop: [0.33, 0.5, 0.75],
            .turn: [0.5, 0.75, 1.0],
            .river: [0.5, 1.0, 1.5]
        ]
        self.raiseSizes = raiseSizes ?? [
            .flop: [0.5, 1.0],
            .turn: [0.75, 1.0],
            .river: [1.0, 1.5]
        ]
        self.allowRaises = allowRaises
    }

    func getRootActions() -> [Action] {
        return [
            Action(type: .check, size: nil),
            Action(type: .bet, size: 0.5)
        ]
    }

    func getActions(
        street: Street,
        history: [Action],
        pot: Float
    ) -> [Action] {
        var actions: [Action] = []

        // Determine if facing a bet
        let facingBet = history.last?.type == .bet || history.last?.type == .raise

        if facingBet {
            // Can fold, call, or raise
            actions.append(Action(type: .fold, size: nil))
            actions.append(Action(type: .call, size: nil))

            if allowRaises {
                let raises = raiseSizes[street] ?? [1.0]
                for size in raises {
                    actions.append(Action(type: .raise, size: size))
                }
            }
        } else {
            // Can check or bet
            actions.append(Action(type: .check, size: nil))

            let bets = betSizes[street] ?? [0.5, 1.0]
            for size in bets {
                actions.append(Action(type: .bet, size: size))
            }
        }

        return actions
    }

    func isRoundClosed(history: [Action], street: Street) -> Bool {
        guard !history.isEmpty else { return false }

        // Round is closed if:
        // 1. Both players checked
        // 2. A bet was called
        // 3. Someone folded

        if history.last?.type == .fold {
            return true
        }

        if history.count >= 2 {
            let lastTwo = history.suffix(2)
            if lastTwo.allSatisfy({ $0.type == .check }) {
                return true
            }
            if lastTwo.first?.type == .bet && lastTwo.last?.type == .call {
                return true
            }
            if lastTwo.first?.type == .raise && lastTwo.last?.type == .call {
                return true
            }
        }

        return false
    }
}
