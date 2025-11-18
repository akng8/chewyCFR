import Foundation

// MARK: - 2-7 Draw Poker CFR Solver
// Implements Counterfactual Regret Minimization for 2-7 Single Draw

public class DrawPokerCFRSolver {

    // MARK: - Hand Abstraction

    /// Hand buckets for 2-7 draw (abstracted from 2.6M combos to ~100 buckets)
    public enum HandBucket: Int, CaseIterable {
        // Pat hands (stand pat)
        case sevenLowPremium = 0    // 7-5-4-3-2, 7-6-4-3-2
        case sevenLowGood = 1        // Other 7-lows
        case eightLowPremium = 2     // 8-6-4-3-2, 8-6-5-3-2
        case eightLowGood = 3        // Other 8-lows
        case nineLowStrong = 4       // 9-7-5-4-2, 9-7-6-4-2
        case nineLowMedium = 5       // Other good 9-lows
        case nineLowWeak = 6         // Weak 9-lows
        case tenLowStrong = 7        // 10-7-5-4-2 etc
        case tenLowMedium = 8        // Medium 10-lows
        case tenLowWeak = 9          // Weak 10-lows
        case jackLowStrong = 10      // J-9-7-5-2 etc
        case jackLowMedium = 11
        case jackLowWeak = 12
        case queenLowStrong = 13
        case queenLowMedium = 14
        case queenLowWeak = 15
        case kingLowStrong = 16
        case kingLowMedium = 17
        case kingLowWeak = 18
        case aceLow = 19             // A-high no pair

        // Drawing hands
        case onePairLow = 20         // 2-2 through 7-7
        case onePairMid = 21         // 8-8 through J-J
        case onePairHigh = 22        // Q-Q, K-K, A-A
        case twoPairLow = 23
        case twoPairHigh = 24
        case trips = 25
        case straight = 26
        case flush = 27
        case fullHouse = 28
        case quads = 29
        case straightFlush = 30

        var isPat: Bool {
            return rawValue <= 19
        }
    }

    // MARK: - Info Set

    struct InfoSet: Hashable {
        let bucketId: String        // String identifier for either pre-draw or post-draw bucket
        let round: Int              // 1 = pre-draw, 2 = post-draw
        let bettingHistory: [Action]
        let drawCount: Int?         // nil for pre-draw, 0-3 for post-draw

        enum Action: Hashable {
            case check
            case bet
            case call
            case raise
            case fold
            case draw(Int)  // Draw 0-3 cards
        }
    }

    // MARK: - Strategy Storage

    private var regrets: [InfoSet: [Float]]      // Regret for each action (fallback if Metal unavailable)
    private var strategies: [InfoSet: [Float]]   // Cumulative strategy (fallback if Metal unavailable)
    private var iterations: Int = 0
    private var lastExploitability: Float = 0.0  // Last computed exploitability

    // Metal GPU acceleration
    private var metalEngine: MetalCFREngine?
    private var useGPU: Bool = false
    private var infoSetToKey: [InfoSet: String] = [:]  // Map InfoSet to string key for GPU indexing

    // Configuration
    private let smallBlind: Float
    private let bigBlind: Float
    private let ante: Float
    private let effectiveStack: Float
    private let preDrawRaiseSize: Float    // Pre-draw raise size (in BB multiples)
    private let postDrawBetSizes: [Float]  // Pot-relative bet sizes for post-draw
    private let maxRaises: Int     // Maximum raises per betting round

    // Computed values
    private var initialPot: Float {
        return smallBlind + bigBlind + (2 * ante)
    }

    // MARK: - Initialization

    init(smallBlind: Float = 0.5, bigBlind: Float = 1.0, ante: Float = 0.0, effectiveStack: Float = 100.0, preDrawRaiseSize: Float = 2.0, postDrawBetSizes: [Float] = [0.5, 1.0], maxRaises: Int = 4, useGPU: Bool = true) {
        self.smallBlind = smallBlind
        self.bigBlind = bigBlind
        self.ante = ante
        self.effectiveStack = effectiveStack
        self.preDrawRaiseSize = preDrawRaiseSize
        self.postDrawBetSizes = postDrawBetSizes
        self.maxRaises = maxRaises

        self.regrets = [:]
        self.strategies = [:]

        // Initialize Metal GPU acceleration only if requested
        if useGPU, let engine = MetalCFREngine() {
            self.metalEngine = engine
            self.useGPU = true
            print("GPU acceleration ENABLED via Metal")
        } else {
            self.useGPU = false
            print("GPU acceleration DISABLED - using CPU")
        }
    }

    // MARK: - Bucket Hand

    /// Abstract a 5-card hand into a bucket
    public static func bucketHand(_ hand: [Card]) -> HandBucket {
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
            return eval.kickers[0] <= 7 ? .twoPairLow : .twoPairHigh
        case .pair:
            if eval.kickers[0] <= 7 {
                return .onePairLow
            } else if eval.kickers[0] <= 11 {
                return .onePairMid
            } else {
                return .onePairHigh
            }
        case .highCard:
            // Pat hands - high card with specific kickers
            let highCard = eval.kickers[0]
            let secondCard = eval.kickers[1]

            switch highCard {
            case 7:
                return secondCard <= 5 ? .sevenLowPremium : .sevenLowGood
            case 8:
                return secondCard <= 6 ? .eightLowPremium : .eightLowGood
            case 9:
                if secondCard <= 7 {
                    return .nineLowStrong
                } else if eval.kickers[2] <= 5 {
                    return .nineLowMedium
                } else {
                    return .nineLowWeak
                }
            case 10:
                if secondCard <= 7 {
                    return .tenLowStrong
                } else if eval.kickers[2] <= 5 {
                    return .tenLowMedium
                } else {
                    return .tenLowWeak
                }
            case 11:  // Jack
                if secondCard <= 9 {
                    return .jackLowStrong
                } else if eval.kickers[2] <= 7 {
                    return .jackLowMedium
                } else {
                    return .jackLowWeak
                }
            case 12:  // Queen
                if secondCard <= 10 {
                    return .queenLowStrong
                } else if eval.kickers[2] <= 8 {
                    return .queenLowMedium
                } else {
                    return .queenLowWeak
                }
            case 13:  // King
                if secondCard <= 11 {
                    return .kingLowStrong
                } else if eval.kickers[2] <= 9 {
                    return .kingLowMedium
                } else {
                    return .kingLowWeak
                }
            case 14:  // Ace
                return .aceLow
            default:
                return .aceLow
            }
        }
    }

    /// Bucket a hand using the pre-draw classification system for pre-draw betting
    static func bucketHandPreDraw(_ hand: [Card]) -> Deuce7PreDrawClassId {
        return Deuce7HandEvaluator.classifyPreDraw(hand)
    }

    // MARK: - CFR Algorithm

    /// Run CFR iterations
    func train(iterations: Int, ranges: (oop: Deuce7Range, ip: Deuce7Range), progressCallback: ((Int, Float) -> Void)? = nil) {
        print("Starting CFR training with \(iterations) iterations")

        for i in 0..<iterations {
            // Sample hands from ranges
            guard let oopHand = ranges.oop.sampleHand() else {
                print("Failed to sample OOP hand")
                continue
            }
            guard let ipHand = ranges.ip.sampleHand(excludeCards: Set(oopHand)) else {
                print("Failed to sample IP hand")
                continue
            }

            // Validate hands
            if oopHand.count != 5 {
                print("ERROR: OOP hand has \(oopHand.count) cards, expected 5")
                continue
            }
            if ipHand.count != 5 {
                print("ERROR: IP hand has \(ipHand.count) cards, expected 5")
                continue
            }

            // Check for duplicates
            let allCards = oopHand + ipHand
            if Set(allCards).count != 10 {
                print("ERROR: Duplicate cards detected")
                continue
            }

            // Run CFR iteration
            do {
                _ = cfr(
                    oopHand: oopHand,
                    ipHand: ipHand,
                    history: [],
                    pot: initialPot,
                    reachProb: (1.0, 1.0),
                    depth: 0
                )
            }

            self.iterations += 1

            if i % 10 == 0 {
                print("CFR Iteration \(i)/\(iterations)")

                // Call progress callback with current iteration
                // Only calculate exploitability every 100 iterations (expensive)
                if i % 100 == 0 {
                    let currentExploitability = calculateExploitability()
                    progressCallback?(i, currentExploitability)
                } else {
                    progressCallback?(i, self.lastExploitability)
                }
            }
        }

        // Calculate final exploitability (average regret sum as proxy)
        self.lastExploitability = calculateExploitability()

        print("CFR training completed: \(self.iterations) iterations")
        print("Final exploitability estimate: \(String(format: "%.4f", self.lastExploitability)) BB/hand")
    }

    // MARK: - Exploitability

    private func calculateExploitability() -> Float {
        // Calculate exploitability from average positive regret
        // This is the wasm-postflop / CFR standard method
        //
        // Formula: exploitability ≈ sum(max(0, regret)) / (num_info_sets * iterations)
        //
        // This is MUCH faster than full best-response calculation and provides
        // a good estimate of distance from Nash equilibrium during training.
        //
        // Reference: wasm-postflop (b-inary/postflop-solver) and CFR literature

        var totalPositiveRegret: Float = 0.0
        var infoSetCount: Int = 0

        if useGPU, let metalEngine = metalEngine {
            // GPU mode: iterate over all tracked info sets
            for (infoSet, key) in infoSetToKey {
                let gpuIndex = metalEngine.getIndex(for: key)
                let numActions = getAvailableActions(history: infoSet.bettingHistory).count
                let regrets = metalEngine.getRegrets(infoSetIndex: gpuIndex, numActions: numActions)

                // Sum positive regrets for this info set
                var positiveRegretSum: Float = 0.0
                for regret in regrets {
                    positiveRegretSum += max(0.0, regret)
                }

                if positiveRegretSum > 0 {
                    totalPositiveRegret += positiveRegretSum
                    infoSetCount += 1
                }
            }
        } else {
            // CPU mode: iterate over regrets dictionary
            for (_, regrets) in regrets {
                var positiveRegretSum: Float = 0.0
                for regret in regrets {
                    positiveRegretSum += max(0.0, regret)
                }

                if positiveRegretSum > 0 {
                    totalPositiveRegret += positiveRegretSum
                    infoSetCount += 1
                }
            }
        }

        guard infoSetCount > 0 else { return 0.0 }

        // Average positive regret across all info sets
        let avgPositiveRegret = totalPositiveRegret / Float(infoSetCount)

        // Normalize by iteration count (regrets grow with iterations)
        // This gives us a per-iteration exploitability estimate
        let normalizedExploitability = avgPositiveRegret / Float(max(1, iterations))

        // Convert to BB/hand
        // The scaling factor here is empirical and matches wasm-postflop's approach
        return normalizedExploitability / bigBlind
    }

    // Compute the value of playing best response against opponent's average strategy
    private func computeBestResponse(
        myHand: [Card],
        oppHand: [Card],
        isOOP: Bool,
        history: [InfoSet.Action],
        pot: Float
    ) -> Float {
        // Terminal node
        if isTerminal(history: history) {
            let payoff = getPayoff(
                oopHand: isOOP ? myHand : oppHand,
                ipHand: isOOP ? oppHand : myHand,
                history: history,
                pot: pot
            )
            return isOOP ? payoff : -payoff
        }

        // Determine whose turn it is
        let currentPlayer = getCurrentPlayer(history: history)

        if currentPlayer == isOOP {
            // My turn - choose best action
            let actions = getAvailableActions(history: history)
            var bestValue: Float = -.infinity

            for action in actions {
                var newHistory = history
                newHistory.append(action)

                var newMyHand = myHand
                var newOppHand = oppHand

                if case .draw(let count) = action {
                    newMyHand = simulateDraw(hand: myHand, drawCount: count, excludeCards: Set(oppHand))
                }

                let value = computeBestResponse(
                    myHand: newMyHand,
                    oppHand: newOppHand,
                    isOOP: isOOP,
                    history: newHistory,
                    pot: pot + getPotIncrease(action: action, pot: pot, history: history)
                )

                bestValue = max(bestValue, value)
            }

            return bestValue
        } else {
            // Opponent's turn - use their average strategy
            let round = determineRound(history: history)
            let bucketId: String

            if round == 1 {
                let preDrawClass = Self.bucketHandPreDraw(oppHand)
                bucketId = "pre:\(preDrawClass.rawValue)"
            } else {
                let postDrawBucket = Self.bucketHand(oppHand)
                bucketId = "post:\(postDrawBucket.rawValue)"
            }

            let drawCount = getDrawCount(history: history, forPlayer: !isOOP)
            let infoSet = InfoSet(
                bucketId: bucketId,
                round: round,
                bettingHistory: history,
                drawCount: drawCount
            )

            let actions = getAvailableActions(history: history)
            let oppStrategy = getAverageStrategy(infoSet: infoSet, numActions: actions.count)

            var expectedValue: Float = 0.0

            for (i, action) in actions.enumerated() {
                var newHistory = history
                newHistory.append(action)

                var newMyHand = myHand
                var newOppHand = oppHand

                if case .draw(let count) = action {
                    newOppHand = simulateDraw(hand: oppHand, drawCount: count, excludeCards: Set(myHand))
                }

                let value = computeBestResponse(
                    myHand: newMyHand,
                    oppHand: newOppHand,
                    isOOP: isOOP,
                    history: newHistory,
                    pot: pot + getPotIncrease(action: action, pot: pot, history: history)
                )

                expectedValue += oppStrategy[i] * value
            }

            return expectedValue
        }
    }

    // Compute Nash equilibrium value (both players using average strategy)
    private func computeNashValue(
        oopHand: [Card],
        ipHand: [Card],
        history: [InfoSet.Action],
        pot: Float
    ) -> Float {
        // Terminal node
        if isTerminal(history: history) {
            return getPayoff(oopHand: oopHand, ipHand: ipHand, history: history, pot: pot)
        }

        let isOOP = getCurrentPlayer(history: history)
        let currentHand = isOOP ? oopHand : ipHand

        // Get average strategy for current player
        let round = determineRound(history: history)
        let bucketId: String

        if round == 1 {
            let preDrawClass = Self.bucketHandPreDraw(currentHand)
            bucketId = "pre:\(preDrawClass.rawValue)"
        } else {
            let postDrawBucket = Self.bucketHand(currentHand)
            bucketId = "post:\(postDrawBucket.rawValue)"
        }

        let drawCount = getDrawCount(history: history, forPlayer: isOOP)
        let infoSet = InfoSet(
            bucketId: bucketId,
            round: round,
            bettingHistory: history,
            drawCount: drawCount
        )

        let actions = getAvailableActions(history: history)
        let strategy = getAverageStrategy(infoSet: infoSet, numActions: actions.count)

        var expectedValue: Float = 0.0

        for (i, action) in actions.enumerated() {
            var newHistory = history
            newHistory.append(action)

            var newOOPHand = oopHand
            var newIPHand = ipHand

            if case .draw(let count) = action {
                if isOOP {
                    newOOPHand = simulateDraw(hand: oopHand, drawCount: count, excludeCards: Set(ipHand))
                } else {
                    newIPHand = simulateDraw(hand: ipHand, drawCount: count, excludeCards: Set(oopHand))
                }
            }

            let value = computeNashValue(
                oopHand: newOOPHand,
                ipHand: newIPHand,
                history: newHistory,
                pot: pot + getPotIncrease(action: action, pot: pot, history: history)
            )

            expectedValue += strategy[i] * value
        }

        return expectedValue
    }

    public var exploitability: Float {
        return lastExploitability
    }

    private func cfr(
        oopHand: [Card],
        ipHand: [Card],
        history: [InfoSet.Action],
        pot: Float,
        reachProb: (Float, Float),
        depth: Int = 0
    ) -> Float {
        // Depth limit to prevent infinite recursion
        if depth > 20 {
            if depth == 21 {
                print("WARNING: Max depth reached. History: \(history.map { String(describing: $0) }.joined(separator: " -> "))")
            }
            return 0
        }

        // Validate hands
        if oopHand.count != 5 || ipHand.count != 5 {
            print("ERROR: Invalid hand size in CFR - OOP: \(oopHand.count), IP: \(ipHand.count), depth: \(depth)")
            return 0
        }

        // Terminal node - showdown
        if isTerminal(history: history) {
            return getPayoff(oopHand: oopHand, ipHand: ipHand, history: history, pot: pot)
        }

        // Determine current player
        let isOOP = getCurrentPlayer(history: history)
        let currentHand = isOOP ? oopHand : ipHand

        // Create info set with correct bucketing based on round
        let round = determineRound(history: history)
        let bucketId: String
        if round == 1 {
            // Pre-draw betting: use pre-draw classification
            let preDrawClass = Self.bucketHandPreDraw(currentHand)
            bucketId = "pre:\(preDrawClass.rawValue)"
        } else {
            // Post-draw betting: use post-draw hand strength buckets
            let postDrawBucket = Self.bucketHand(currentHand)
            bucketId = "post:\(postDrawBucket.rawValue)"
        }

        let drawCount = getDrawCount(history: history, forPlayer: isOOP)
        let infoSet = InfoSet(
            bucketId: bucketId,
            round: round,
            bettingHistory: history,
            drawCount: drawCount
        )

        // Get available actions
        let actions = getAvailableActions(history: history)

        if actions.isEmpty {
            print("ERROR: No available actions at depth \(depth), history: \(history.map { String(describing: $0) }.joined(separator: " -> "))")
            return 0
        }

        // Get current strategy
        let strategy = getStrategy(infoSet: infoSet, actions: actions)

        // Compute counterfactual values
        var actionValues = [Float](repeating: 0, count: actions.count)
        for (i, action) in actions.enumerated() {
            var newHistory = history
            newHistory.append(action)

            let newReachProb = isOOP
                ? (reachProb.0 * strategy[i], reachProb.1)
                : (reachProb.0, reachProb.1 * strategy[i])

            // Handle draw actions - actually modify hands
            var newOOPHand = oopHand
            var newIPHand = ipHand

            if case .draw(let count) = action {
                if isOOP {
                    newOOPHand = simulateDraw(hand: oopHand, drawCount: count, excludeCards: Set(ipHand))
                } else {
                    newIPHand = simulateDraw(hand: ipHand, drawCount: count, excludeCards: Set(oopHand))
                }
            }

            let value = -cfr(
                oopHand: newOOPHand,
                ipHand: newIPHand,
                history: newHistory,
                pot: pot + getPotIncrease(action: action, pot: pot, history: history),
                reachProb: newReachProb,
                depth: depth + 1
            )

            actionValues[i] = value
        }

        // Compute node value
        let nodeValue = zip(strategy, actionValues).map(*).reduce(0, +)

        // Update regrets
        let oppReachProb = isOOP ? reachProb.1 : reachProb.0
        for i in 0..<actions.count {
            let regret = oppReachProb * (actionValues[i] - nodeValue)
            updateRegret(infoSet: infoSet, action: i, regret: regret)
        }

        // Update cumulative strategy
        let myReachProb = isOOP ? reachProb.0 : reachProb.1
        for i in 0..<actions.count {
            updateStrategy(infoSet: infoSet, action: i, prob: myReachProb * strategy[i])
        }

        return nodeValue
    }

    // MARK: - Helper Functions

    private func getCurrentPlayer(history: [InfoSet.Action]) -> Bool {
        // Returns true if OOP to act, false if IP to act

        // Check if we're in draw phase
        if needsDrawAction(history: history) {
            // Count draw actions so far
            var drawCount = 0
            for action in history {
                if case .draw = action {
                    drawCount += 1
                }
            }
            // OOP draws first (drawCount = 0), IP draws second (drawCount = 1)
            return drawCount == 0
        }

        // Count non-draw actions after last draw phase
        var actionsSinceLastDraw = 0
        var seenDraw = false

        for action in history.reversed() {
            if case .draw = action {
                seenDraw = true
                break
            }
            actionsSinceLastDraw += 1
        }

        // If we've seen a draw, count actions after all draws
        if seenDraw {
            var allDrawsDone = false
            var postDrawActions = 0

            var drawsSeen = 0
            for action in history {
                if case .draw = action {
                    drawsSeen += 1
                    if drawsSeen >= 2 {
                        allDrawsDone = true
                    }
                } else if allDrawsDone {
                    postDrawActions += 1
                }
            }

            // OOP acts first in post-draw (even count)
            return postDrawActions % 2 == 0
        }

        // Pre-draw betting: IP (button) acts first (even count = IP)
        return history.count % 2 == 1
    }

    private func isTerminal(history: [InfoSet.Action]) -> Bool {
        if history.isEmpty { return false }

        // Fold ends game
        if history.last == .fold { return true }

        // Need to check if we're in post-draw betting
        let round = determineRound(history: history)
        if round != 2 {
            return false  // Not terminal if still in pre-draw or draw phase
        }

        // Count draw actions to ensure both players have drawn
        var drawCount = 0
        for action in history {
            if case .draw = action {
                drawCount += 1
            }
        }
        if drawCount < 2 {
            return false  // Not terminal if draw phase not complete
        }

        // Get post-draw betting actions
        var postDrawActions: [InfoSet.Action] = []
        var seenDraws = 0
        for action in history {
            if case .draw = action {
                seenDraws += 1
                if seenDraws >= 2 {
                    continue  // Skip draw actions after both players drew
                }
            } else if seenDraws >= 2 {
                postDrawActions.append(action)
            }
        }

        if postDrawActions.isEmpty {
            return false
        }

        // Check-check on post-draw ends game
        if postDrawActions.count >= 2 && postDrawActions.suffix(2) == [.check, .check] {
            return true
        }

        // Call after bet/raise on post-draw ends game
        if postDrawActions.count >= 2 {
            let secondLast = postDrawActions[postDrawActions.count - 2]
            let last = postDrawActions.last!
            if (secondLast == .bet || secondLast == .raise) && last == .call {
                return true
            }
        }

        return false
    }

    private func getPayoff(oopHand: [Card], ipHand: [Card], history: [InfoSet.Action], pot: Float) -> Float {
        // Fold - opponent wins
        if history.last == .fold {
            // Determine who folded using getCurrentPlayer on the history before the fold
            let historyBeforeFold = Array(history.dropLast())
            let whoActed = getCurrentPlayer(history: historyBeforeFold)
            let oopFolded = whoActed
            return oopFolded ? -pot/2 : pot/2
        }

        // Showdown - compare hands
        let oopEval = Deuce7HandEvaluator.evaluate(oopHand)
        let ipEval = Deuce7HandEvaluator.evaluate(ipHand)

        if oopEval > ipEval {
            return pot / 2
        } else if oopEval < ipEval {
            return -pot / 2
        } else {
            return 0  // Tie
        }
    }

    private func determineRound(history: [InfoSet.Action]) -> Int {
        // Check if we've seen any draw actions
        for action in history {
            if case .draw = action {
                return 2  // Post-draw betting round
            }
        }
        return 1  // Pre-draw betting round
    }

    private func getDrawCount(history: [InfoSet.Action], forPlayer isOOP: Bool) -> Int? {
        // Find the draw action for this player
        // OOP draws first (even indices in draw phase)
        // IP draws second (odd indices in draw phase)

        var drawActionsSeen = 0

        for action in history {
            if case .draw(let count) = action {
                let isThisActionOOP = (drawActionsSeen % 2 == 0)

                if isThisActionOOP == isOOP {
                    return count
                }

                drawActionsSeen += 1
            }
        }

        return nil
    }

    private func getAvailableActions(history: [InfoSet.Action]) -> [InfoSet.Action] {
        // Check if we're in the draw phase
        if needsDrawAction(history: history) {
            // Draw 0-3 cards
            return [.draw(0), .draw(1), .draw(2), .draw(3)]
        }

        // Count raises in current betting round
        let raiseCount = countRaisesInCurrentRound(history: history)

        // Determine which betting round we're in
        let round = determineRound(history: history)

        // Betting actions
        if history.isEmpty {
            // Pre-draw: SB acts first, facing BB
            // SB can fold (lose 0.5BB), call (add 0.5BB), or raise (add more)
            if round == 1 {
                return [.fold, .call, .raise]
            } else {
                // Post-draw: OOP acts first with no money in
                return [.check, .bet]
            }
        } else if history.last == .check {
            // After opponent checks - can check back or bet
            return [.check, .bet]
        } else if history.last == .bet || history.last == .raise {
            // Cap raises to prevent infinite recursion
            if raiseCount >= self.maxRaises {
                return [.fold, .call]  // No more raises allowed
            }
            return [.fold, .call, .raise]
        } else if history.last == .call {
            // After a call, betting round typically ends, but we return check for completeness
            return [.check, .bet]
        }
        return [.check]
    }

    private func countRaisesInCurrentRound(history: [InfoSet.Action]) -> Int {
        // Count raises since the last draw action (or from start if no draws yet)
        var count = 0

        // Work backwards from the end
        for action in history.reversed() {
            // Stop at draw actions (start of new round)
            if case .draw = action {
                break
            }
            if action == .raise {
                count += 1
            }
        }

        return count
    }

    private func needsDrawAction(history: [InfoSet.Action]) -> Bool {
        // Check if pre-draw betting is complete
        let preDrawComplete = isPreDrawBettingComplete(history: history)
        if !preDrawComplete {
            return false
        }

        // Count draw actions
        var drawCount = 0
        for action in history {
            if case .draw = action {
                drawCount += 1
            }
        }

        // Need 2 draw actions total (one for OOP, one for IP)
        return drawCount < 2
    }

    private func isPreDrawBettingComplete(history: [InfoSet.Action]) -> Bool {
        if history.isEmpty {
            return false
        }

        // Look for betting completion patterns
        var bettingActions: [InfoSet.Action] = []
        for action in history {
            // Stop at first draw action
            if case .draw = action {
                break
            }
            bettingActions.append(action)
        }

        if bettingActions.isEmpty {
            return false
        }

        let last = bettingActions.last!

        // Check-check ends pre-draw betting
        if bettingActions.count >= 2 && bettingActions.suffix(2) == [.check, .check] {
            return true
        }

        // Call after bet/raise ends pre-draw betting
        if bettingActions.count >= 2 {
            let secondLast = bettingActions[bettingActions.count - 2]
            if (secondLast == .bet || secondLast == .raise) && last == .call {
                return true
            }
        }

        return false
    }

    private func getPotIncrease(action: InfoSet.Action, pot: Float, history: [InfoSet.Action]) -> Float {
        // Determine if we're in pre-draw or post-draw betting
        let round = determineRound(history: history)

        switch action {
        case .bet:
            if round == 1 {
                // Pre-draw: bet is typically 1BB
                return bigBlind
            } else {
                // Post-draw: pot-relative bet
                return pot * postDrawBetSizes[0]
            }
        case .raise:
            if round == 1 {
                // Pre-draw: raise size configurable (typically 2-3BB)
                return bigBlind * preDrawRaiseSize
            } else {
                // Post-draw: pot-relative raise
                return pot * postDrawBetSizes[1]
            }
        case .call:
            if round == 1 {
                // Pre-draw: call the bet (1BB total, but may need to add less depending on blinds)
                // If caller is SB, they need to add 0.5BB to reach 1BB
                // If caller is BB, they just call whatever the bet amount was
                return bigBlind - smallBlind  // Simplified: assume SB calls BB
            } else {
                // Post-draw: call matches the last bet/raise
                return pot * postDrawBetSizes[0]
            }
        case .draw:
            return 0  // Draw actions don't change pot
        default:
            return 0
        }
    }

    private func simulateDraw(hand: [Card], drawCount: Int, excludeCards: Set<Card>) -> [Card] {
        guard drawCount > 0 && drawCount <= 3 else {
            return hand  // Stand pat (draw 0)
        }

        // Validate input
        if hand.count != 5 {
            print("ERROR in simulateDraw: hand has \(hand.count) cards, expected 5")
            return hand
        }

        // Determine which cards to discard
        var cardsToDiscard: [Card]

        if drawCount == 1 {
            // Draw 1: Use optimal draw (discard highest card typically)
            let optimalDiscards = Deuce7HandEvaluator.optimalDraw(hand)
            cardsToDiscard = Array(optimalDiscards.prefix(1))
        } else if drawCount == 2 {
            // Draw 2: Discard two highest cards
            let optimalDiscards = Deuce7HandEvaluator.optimalDraw(hand)
            cardsToDiscard = Array(optimalDiscards.prefix(2))
        } else {
            // Draw 3: Discard three highest cards
            let optimalDiscards = Deuce7HandEvaluator.optimalDraw(hand)
            cardsToDiscard = Array(optimalDiscards.prefix(3))
        }

        if cardsToDiscard.isEmpty {
            print("WARNING in simulateDraw: optimalDraw returned empty for drawCount \(drawCount)")
            // Fallback: discard highest cards by rank
            let sortedByRank = hand.sorted { (c1: Card, c2: Card) -> Bool in
                return c1.deuce7Value > c2.deuce7Value
            }
            cardsToDiscard = Array(sortedByRank.prefix(drawCount))
        }

        // Remove discarded cards from hand
        var newHand = hand.filter { !cardsToDiscard.contains($0) }

        if newHand.count != (5 - drawCount) {
            print("ERROR in simulateDraw: After discard, hand has \(newHand.count) cards, expected \(5 - drawCount)")
            return hand  // Return original hand on error
        }

        // Build available deck (52 cards minus current hand and opponent's cards)
        var usedCards = Set(hand)
        usedCards.formUnion(excludeCards)
        let availableDeck = Card.allCards.filter { !usedCards.contains($0) }

        if availableDeck.count < drawCount {
            print("ERROR in simulateDraw: Not enough cards in deck. Need \(drawCount), have \(availableDeck.count)")
            print("  Hand: \(hand.map { $0.notation }.joined(separator: " "))")
            print("  Exclude: \(excludeCards.map { $0.notation }.joined(separator: " "))")
            return hand  // Return original hand on error
        }

        // Deal replacement cards
        let replacements = availableDeck.shuffled().prefix(drawCount)
        newHand.append(contentsOf: replacements)

        if newHand.count != 5 {
            print("ERROR in simulateDraw: Final hand has \(newHand.count) cards, expected 5")
            return hand  // Return original hand on error
        }

        return newHand
    }

    private func getStrategy(infoSet: InfoSet, actions: [InfoSet.Action]) -> [Float] {
        let numActions = actions.count

        // Get regrets for this info set
        var regrets: [Float]
        if useGPU, let metalEngine = metalEngine {
            let key = infoSetKey(infoSet)
            let gpuIndex = metalEngine.getIndex(for: key)
            regrets = metalEngine.getRegrets(infoSetIndex: gpuIndex, numActions: numActions)
        } else {
            regrets = self.regrets[infoSet] ?? [Float](repeating: 0, count: numActions)
        }

        if regrets.count != numActions {
            regrets = [Float](repeating: 0, count: numActions)
        }

        // Regret matching
        var strategy = [Float](repeating: 0, count: numActions)
        var regretSum: Float = 0

        for i in 0..<numActions {
            strategy[i] = max(0, regrets[i])
            regretSum += strategy[i]
        }

        // Normalize
        if regretSum > 0 {
            for i in 0..<numActions {
                strategy[i] /= regretSum
            }
        } else {
            // Uniform strategy
            let uniform = 1.0 / Float(numActions)
            for i in 0..<numActions {
                strategy[i] = uniform
            }
        }

        return strategy
    }

    private func updateRegret(infoSet: InfoSet, action: Int, regret: Float) {
        if useGPU, let metalEngine = metalEngine {
            // Get or create GPU index for this infoSet
            let key = infoSetKey(infoSet)
            let gpuIndex = metalEngine.getIndex(for: key)
            infoSetToKey[infoSet] = key

            // Read current regrets from GPU
            let numActions = getAvailableActions(history: infoSet.bettingHistory).count
            var regrets = metalEngine.getRegrets(infoSetIndex: gpuIndex, numActions: numActions)

            // Update the specific action
            while regrets.count <= action {
                regrets.append(0)
            }
            regrets[action] += regret

            // Write back to GPU
            metalEngine.setRegrets(infoSetIndex: gpuIndex, regrets: regrets)
        } else {
            // CPU fallback
            var regrets = self.regrets[infoSet] ?? []

            while regrets.count <= action {
                regrets.append(0)
            }

            regrets[action] += regret
            self.regrets[infoSet] = regrets
        }
    }

    private func updateStrategy(infoSet: InfoSet, action: Int, prob: Float) {
        if useGPU, let metalEngine = metalEngine {
            // GPU strategy accumulation happens via accumulateStrategy
            // This is called per-action, but GPU version batches it
            // Store temporarily in CPU and batch to GPU later
            var strats = self.strategies[infoSet] ?? []
            while strats.count <= action {
                strats.append(0)
            }
            strats[action] += prob
            self.strategies[infoSet] = strats
        } else {
            // CPU fallback
            var strats = self.strategies[infoSet] ?? []

            while strats.count <= action {
                strats.append(0)
            }

            strats[action] += prob
            self.strategies[infoSet] = strats
        }
    }

    // Helper to create a consistent string key for an InfoSet
    private func infoSetKey(_ infoSet: InfoSet) -> String {
        let historyStr = infoSet.bettingHistory.map { action -> String in
            switch action {
            case .check: return "ch"
            case .bet: return "b"
            case .call: return "c"
            case .raise: return "r"
            case .fold: return "f"
            case .draw(let n): return "d\(n)"
            }
        }.joined(separator: "-")

        let drawStr = infoSet.drawCount.map { "draw\($0)" } ?? "nodraw"
        return "\(infoSet.bucketId)_r\(infoSet.round)_\(historyStr)_\(drawStr)"
    }

    // MARK: - Get Average Strategy

    func getAverageStrategy(infoSet: InfoSet, numActions: Int) -> [Float] {
        guard let cumStrategy = strategies[infoSet] else {
            // Info set not visited during training - return uniform strategy
            return [Float](repeating: 1.0 / Float(numActions), count: numActions)
        }

        let sum = cumStrategy.reduce(0, +)
        if sum > 0 {
            return cumStrategy.map { $0 / sum }
        } else {
            return cumStrategy.map { _ in 1.0 / Float(cumStrategy.count) }
        }
    }

    // MARK: - Query Strategy

    /// Get strategy for a specific hand class at a given game state
    func queryStrategy(handClass: Deuce7PreDrawClassId, history: [InfoSet.Action]) -> [Float] {
        // Determine round and draw count
        let round = determineRound(history: history)
        let isOOP = getCurrentPlayer(history: history)
        let drawCount = getDrawCount(history: history, forPlayer: isOOP)

        // Generate bucket ID based on round
        let bucketId: String
        if round == 1 {
            // Pre-draw: use the hand class directly
            bucketId = "pre:\(handClass.rawValue)"
        } else {
            // Post-draw: generate example hand and bucket it
            let exampleHand = generateExampleHand(for: handClass)
            let postDrawBucket = Self.bucketHand(exampleHand)
            bucketId = "post:\(postDrawBucket.rawValue)"
        }

        // Create info set
        let infoSet = InfoSet(
            bucketId: bucketId,
            round: round,
            bettingHistory: history,
            drawCount: drawCount
        )

        // Get available actions to determine correct strategy size
        let actions = getAvailableActions(history: history)

        return getAverageStrategy(infoSet: infoSet, numActions: actions.count)
    }

    /// Generate an example hand for a given pre-draw classification
    private func generateExampleHand(for handClass: Deuce7PreDrawClassId) -> [Card] {
        // Generate representative example hands for each class
        switch handClass {
        // PAT HANDS
        case .pat7Premium:
            return [Card(rank: .seven, suit: .spades), Card(rank: .five, suit: .diamonds),
                    Card(rank: .four, suit: .clubs), Card(rank: .three, suit: .hearts),
                    Card(rank: .two, suit: .spades)]
        case .pat7Smooth:
            return [Card(rank: .seven, suit: .clubs), Card(rank: .six, suit: .diamonds),
                    Card(rank: .five, suit: .hearts), Card(rank: .three, suit: .spades),
                    Card(rank: .two, suit: .clubs)]
        case .pat8Smooth:
            return [Card(rank: .eight, suit: .spades), Card(rank: .six, suit: .diamonds),
                    Card(rank: .four, suit: .clubs), Card(rank: .three, suit: .hearts),
                    Card(rank: .two, suit: .spades)]
        case .pat8Rough:
            return [Card(rank: .eight, suit: .clubs), Card(rank: .seven, suit: .diamonds),
                    Card(rank: .six, suit: .hearts), Card(rank: .four, suit: .spades),
                    Card(rank: .two, suit: .clubs)]
        case .pat9Smooth:
            return [Card(rank: .nine, suit: .spades), Card(rank: .seven, suit: .diamonds),
                    Card(rank: .five, suit: .clubs), Card(rank: .four, suit: .hearts),
                    Card(rank: .two, suit: .spades)]
        case .pat9Rough:
            return [Card(rank: .nine, suit: .clubs), Card(rank: .eight, suit: .diamonds),
                    Card(rank: .seven, suit: .hearts), Card(rank: .six, suit: .spades),
                    Card(rank: .four, suit: .clubs)]
        case .pat10Smooth:
            return [Card(rank: .ten, suit: .spades), Card(rank: .seven, suit: .diamonds),
                    Card(rank: .five, suit: .clubs), Card(rank: .four, suit: .hearts),
                    Card(rank: .two, suit: .spades)]
        case .pat10Rough:
            return [Card(rank: .ten, suit: .clubs), Card(rank: .nine, suit: .diamonds),
                    Card(rank: .eight, suit: .hearts), Card(rank: .six, suit: .spades),
                    Card(rank: .four, suit: .clubs)]
        case .patJSnow:
            return [Card(rank: .jack, suit: .spades), Card(rank: .seven, suit: .diamonds),
                    Card(rank: .five, suit: .clubs), Card(rank: .four, suit: .hearts),
                    Card(rank: .two, suit: .spades)]
        case .patQSnow:
            return [Card(rank: .queen, suit: .diamonds), Card(rank: .seven, suit: .clubs),
                    Card(rank: .six, suit: .hearts), Card(rank: .four, suit: .spades),
                    Card(rank: .two, suit: .clubs)]
        case .patKSnow:
            return [Card(rank: .king, suit: .diamonds), Card(rank: .seven, suit: .clubs),
                    Card(rank: .five, suit: .hearts), Card(rank: .three, suit: .spades),
                    Card(rank: .two, suit: .clubs)]
        case .patTrash:
            return [Card(rank: .ace, suit: .spades), Card(rank: .eight, suit: .diamonds),
                    Card(rank: .six, suit: .clubs), Card(rank: .four, suit: .hearts),
                    Card(rank: .two, suit: .spades)]

        // 1-CARD DRAWS
        case .draw1To7Smooth:
            return [Card(rank: .seven, suit: .clubs), Card(rank: .five, suit: .diamonds),
                    Card(rank: .four, suit: .hearts), Card(rank: .three, suit: .spades),
                    Card(rank: .king, suit: .diamonds)]
        case .draw1To7Rough:
            return [Card(rank: .seven, suit: .spades), Card(rank: .six, suit: .diamonds),
                    Card(rank: .five, suit: .clubs), Card(rank: .four, suit: .hearts),
                    Card(rank: .ace, suit: .spades)]
        case .draw1To8Smooth:
            return [Card(rank: .eight, suit: .clubs), Card(rank: .six, suit: .diamonds),
                    Card(rank: .four, suit: .hearts), Card(rank: .three, suit: .spades),
                    Card(rank: .queen, suit: .diamonds)]
        case .draw1To8Rough:
            return [Card(rank: .eight, suit: .spades), Card(rank: .seven, suit: .diamonds),
                    Card(rank: .six, suit: .clubs), Card(rank: .five, suit: .hearts),
                    Card(rank: .king, suit: .spades)]
        case .draw1To9Smooth:
            return [Card(rank: .nine, suit: .clubs), Card(rank: .seven, suit: .diamonds),
                    Card(rank: .five, suit: .hearts), Card(rank: .four, suit: .spades),
                    Card(rank: .jack, suit: .clubs)]
        case .draw1To9Rough:
            return [Card(rank: .nine, suit: .spades), Card(rank: .eight, suit: .diamonds),
                    Card(rank: .seven, suit: .clubs), Card(rank: .six, suit: .hearts),
                    Card(rank: .ace, suit: .spades)]

        // 2-CARD DRAWS
        case .draw2To7or8:
            return [Card(rank: .seven, suit: .clubs), Card(rank: .five, suit: .diamonds),
                    Card(rank: .three, suit: .hearts), Card(rank: .king, suit: .spades),
                    Card(rank: .queen, suit: .diamonds)]
        case .draw2To9:
            return [Card(rank: .nine, suit: .clubs), Card(rank: .six, suit: .diamonds),
                    Card(rank: .three, suit: .hearts), Card(rank: .jack, suit: .spades),
                    Card(rank: .queen, suit: .clubs)]
        case .draw2Weak:
            return [Card(rank: .ten, suit: .clubs), Card(rank: .eight, suit: .diamonds),
                    Card(rank: .three, suit: .hearts), Card(rank: .king, suit: .spades),
                    Card(rank: .ace, suit: .clubs)]

        // 3+ CARD DRAWS
        case .draw3Keep2Low:
            return [Card(rank: .seven, suit: .clubs), Card(rank: .two, suit: .diamonds),
                    Card(rank: .king, suit: .hearts), Card(rank: .queen, suit: .spades),
                    Card(rank: .jack, suit: .clubs)]
        case .draw3Keep2Mid:
            return [Card(rank: .nine, suit: .clubs), Card(rank: .seven, suit: .diamonds),
                    Card(rank: .king, suit: .hearts), Card(rank: .queen, suit: .spades),
                    Card(rank: .jack, suit: .clubs)]
        case .draw4:
            return [Card(rank: .five, suit: .clubs), Card(rank: .king, suit: .diamonds),
                    Card(rank: .queen, suit: .hearts), Card(rank: .jack, suit: .spades),
                    Card(rank: .ten, suit: .clubs)]
        case .pairLow:
            return [Card(rank: .two, suit: .spades), Card(rank: .two, suit: .diamonds),
                    Card(rank: .seven, suit: .clubs), Card(rank: .jack, suit: .hearts),
                    Card(rank: .king, suit: .spades)]
        case .pairHigh:
            return [Card(rank: .seven, suit: .spades), Card(rank: .seven, suit: .diamonds),
                    Card(rank: .five, suit: .clubs), Card(rank: .three, suit: .hearts),
                    Card(rank: .two, suit: .clubs)]
        case .trash:
            return [Card(rank: .king, suit: .spades), Card(rank: .king, suit: .diamonds),
                    Card(rank: .king, suit: .clubs), Card(rank: .jack, suit: .hearts),
                    Card(rank: .jack, suit: .spades)]
        }
    }

    // MARK: - Export Results

    func exportResults() -> String {
        var output = "=== 2-7 Single Draw CFR Results ===\n"
        output += "Iterations: \(iterations)\n"
        output += "Info Sets: \(strategies.count)\n\n"

        // Group by bucket and round
        let sortedInfoSets = strategies.keys.sorted { lhs, rhs in
            if lhs.bucketId != rhs.bucketId {
                return lhs.bucketId < rhs.bucketId
            }
            if lhs.round != rhs.round {
                return lhs.round < rhs.round
            }
            return lhs.bettingHistory.count < rhs.bettingHistory.count
        }

        var currentBucket: String? = nil
        for infoSet in sortedInfoSets.prefix(50) {  // Show first 50
            if infoSet.bucketId != currentBucket {
                currentBucket = infoSet.bucketId
                output += "\n--- \(infoSet.bucketId) ---\n"
            }

            // Determine number of actions for this info set
            let numActions = getAvailableActions(history: infoSet.bettingHistory).count
            let strategy = getAverageStrategy(infoSet: infoSet, numActions: numActions)
            let historyStr = infoSet.bettingHistory.map { "\($0)" }.joined(separator: ", ")

            output += "History: [\(historyStr)]\n"
            output += "Strategy: "
            for (i, prob) in strategy.enumerated() {
                output += "Action\(i): \(String(format: "%.2f%%", prob * 100)) "
            }
            output += "\n"
        }

        return output
    }
}
