import Foundation
import SwiftUI
import Metal

// MARK: - Poker Solver View Model

@available(macOS 13.0, *)
class PokerSolverViewModel: ObservableObject {
    // Game variant selection
    @Published var selectedGameVariant: GameVariant? = nil

    // Game variant
    @Published var gameVariant: GameVariant = .nlhe {
        didSet {
            // Reset board and ranges when variant changes
            if gameVariant != oldValue {
                board = []
                hasResults = false
            }
        }
    }

    var showGameSelection: Bool {
        selectedGameVariant == nil
    }

    // Board and ranges
    @Published var board: [Card] = []
    @Published var oopRange = Range()
    @Published var ipRange = Range()

    // Game configuration
    @Published var startingPot: Float = 10.0
    @Published var effectiveStack: Float = 100.0
    @Published var maxIterations: Int = 1000
    @Published var targetExploitability: Float = 0.5

    // Betting tree configuration
    @Published var flopBetSizes: [Float] = [0.33, 0.5, 0.75]
    @Published var turnBetSizes: [Float] = [0.5, 0.75, 1.0]
    @Published var riverBetSizes: [Float] = [0.5, 1.0, 1.5]
    @Published var flopRaiseSizes: [Float] = [0.5, 1.0]
    @Published var turnRaiseSizes: [Float] = [0.75, 1.0]
    @Published var riverRaiseSizes: [Float] = [1.0, 1.5]
    @Published var allowRaises: Bool = true

    // Solver state
    @Published var isRunning = false
    @Published var hasResults = false
    @Published var currentIteration: Int = 0
    @Published var currentExploitability: Float = 100.0
    @Published var iterationsPerSecond: Double = 0.0

    // Results
    @Published var numInfoSets: Int = 0
    @Published var numActions: Int = 3
    @Published var avgIterationTime: Double = 0.0
    @Published var totalSolveTime: Double = 0.0
    @Published var oopStrategies: [HandStrategy] = []
    @Published var ipStrategies: [HandStrategy] = []
    @Published var gameNodes: [UIGameNode] = []
    @Published var currentNodeIndex: Int = 0

    // Private
    private var solver: CFRSolver?
    private var device: MTLDevice?
    private var commandQueue: MTLCommandQueue?
    private var timer: Timer?
    private var solveStartTime: Date?
    private var equityCalculator: EquityCalculator?

    var canSolve: Bool {
        if isRunning {
            return false
        }

        // For flop games, need at least 3 board cards
        if gameVariant.config.gameType == .flop {
            return board.count >= 3
        }

        // For draw games, can always solve (no board required)
        return true
    }

    var solveProgress: Double {
        guard maxIterations > 0 else { return 0 }
        return Double(currentIteration) / Double(maxIterations)
    }

    var hasConverged: Bool {
        currentExploitability <= targetExploitability
    }

    init() {
        initializeMetal()

        // Load default ranges
        oopRange.loadPreset(.top25)
        ipRange.loadPreset(.top25)
    }

    private func initializeMetal() {
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue() else {
            print("Failed to initialize Metal")
            return
        }

        self.device = device
        self.commandQueue = queue

        // Initialize equity calculator
        equityCalculator = EquityCalculator(device: device, commandQueue: queue)
    }

    func solve() {
        if isRunning {
            stop()
        } else {
            start()
        }
    }

    private func start() {
        guard canSolve else { return }

        // Reset state
        currentIteration = 0
        hasResults = false
        solveStartTime = Date()

        // Calculate number of info sets based on board and ranges
        // For now, use a simplified calculation
        numInfoSets = calculateInfoSets()

        // Create solver
        guard let device = device,
              let queue = commandQueue else {
            print("Metal not initialized")
            return
        }

        // Create betting tree with configured sizes
        let bettingTree = BettingTree(
            potSize: startingPot,
            effectiveStack: effectiveStack,
            betSizes: [
                .flop: flopBetSizes,
                .turn: turnBetSizes,
                .river: riverBetSizes
            ],
            raiseSizes: [
                .flop: flopRaiseSizes,
                .turn: turnRaiseSizes,
                .river: riverRaiseSizes
            ],
            allowRaises: allowRaises
        )

        solver = CFRSolver(device: device,
                          commandQueue: queue,
                          numInfoSets: numInfoSets,
                          numActions: numActions)

        guard solver != nil else {
            print("Failed to create solver")
            return
        }

        isRunning = true
        hasResults = true

        // Start timer
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.runIterations()
        }
    }

    private func stop() {
        isRunning = false
        timer?.invalidate()
        timer = nil

        if let startTime = solveStartTime {
            totalSolveTime = Date().timeIntervalSince(startTime)
        }

        // Generate mock strategies for visualization
        generateMockStrategies()
    }

    private func generateMockStrategies() {
        // Build game tree
        buildGameTree()

        // Get current node
        guard !gameNodes.isEmpty else { return }
        let currentNode = gameNodes[currentNodeIndex]

        // Generate strategies based on current node
        if currentNode.position == .oop {
            oopStrategies = HandType.allHandTypes.compactMap { handType in
                let weight = oopRange.getWeight(for: handType)
                guard weight > 0 else { return nil }
                return HandStrategy.mock(for: handType, validActions: currentNode.availableActions)
            }
            ipStrategies = []
        } else {
            ipStrategies = HandType.allHandTypes.compactMap { handType in
                let weight = ipRange.getWeight(for: handType)
                guard weight > 0 else { return nil }
                return HandStrategy.mock(for: handType, validActions: currentNode.availableActions)
            }
            oopStrategies = []
        }
    }

    private func buildGameTree() {
        gameNodes = []
        currentNodeIndex = 0

        let pot = startingPot

        // Node 1: OOP first to act
        gameNodes.append(UIGameNode(
            position: .oop,
            actionSequence: [],
            availableActions: [.check, .bet],
            potSize: pot
        ))

        // Node 2: IP after OOP checks
        gameNodes.append(UIGameNode(
            position: .ip,
            actionSequence: [.check],
            availableActions: [.check, .bet],
            potSize: pot
        ))

        // Node 3: OOP after IP bets (after OOP checked)
        let betSize = pot * 0.5
        gameNodes.append(UIGameNode(
            position: .oop,
            actionSequence: [.check, .bet],
            availableActions: [.fold, .call, .raise],
            potSize: pot + betSize
        ))

        // Node 4: IP after OOP bets (OOP bet first)
        gameNodes.append(UIGameNode(
            position: .ip,
            actionSequence: [.bet],
            availableActions: [.fold, .call, .raise],
            potSize: pot + betSize
        ))

        // Node 5: OOP after IP raises (after OOP bet, IP raised)
        let raiseSize = (pot + betSize) * 0.75
        gameNodes.append(UIGameNode(
            position: .oop,
            actionSequence: [.bet, .raise],
            availableActions: [.fold, .call, .raise],
            potSize: pot + betSize + raiseSize
        ))
    }

    func selectNode(_ index: Int) {
        guard index < gameNodes.count else { return }
        currentNodeIndex = index
        generateMockStrategies()
    }

    private func runIterations() {
        guard let solver = solver, isRunning else { return }

        let batchSize = 10
        let startTime = Date()

        for _ in 0..<batchSize {
            solver.runIteration()
            currentIteration += 1

            // Check stopping conditions
            if currentIteration >= maxIterations {
                stop()
                return
            }
        }

        let duration = Date().timeIntervalSince(startTime)
        iterationsPerSecond = Double(batchSize) / duration
        avgIterationTime = duration / Double(batchSize) * 1000.0 // ms

        // Update exploitability (placeholder - would need real calculation)
        currentExploitability = max(0.1, 100.0 * exp(-Float(currentIteration) / 200.0))

        // Auto-stop if converged
        if hasConverged {
            stop()
        }
    }

    private func calculateInfoSets() -> Int {
        // Simplified calculation
        // In a real implementation, this would be based on:
        // - Number of possible hole card combinations in ranges
        // - Number of board runouts
        // - Betting tree complexity

        let oopCombos = max(1, oopRange.totalCombos)
        let ipCombos = max(1, ipRange.totalCombos)

        // Rough estimate: combos * board possibilities * betting actions
        let boardFactor = board.count >= 5 ? 1 : (board.count >= 4 ? 46 : 1081)

        return min(50000, (oopCombos + ipCombos) * boardFactor / 100)
    }
}
