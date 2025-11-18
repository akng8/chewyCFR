import SwiftUI

// MARK: - Draw Poker Interface for 2-7 Single Draw

@available(macOS 13.0, *)
struct DrawPokerView: View {
    @ObservedObject var viewModel: PokerSolverViewModel

    @State private var oopHand: [Card] = []
    @State private var ipHand: [Card] = []
    @State private var oopDiscards: Set<Card> = []
    @State private var ipDiscards: Set<Card> = []
    @State private var showingCardPicker = false
    @State private var selectedHandSlot: HandSlot? = nil

    // Range selection
    @State private var oopRange: Deuce7Range = .standard
    @State private var ipRange: Deuce7Range = .standard
    @State private var useRangeMode: Bool = false

    // CFR solver state
    @State private var cfrResults: String = ""
    @State private var showResults: Bool = false
    @State private var solverInstance: DrawPokerCFRSolver? = nil

    // Game configuration
    @State private var initialPot: Double = 10.0
    @State private var effectiveStack: Double = 100.0
    @State private var preDrawRaiseSize: Double = 2.0
    @State private var betSize1: Double = 0.5
    @State private var betSize2: Double = 1.0
    @State private var cfrIterations: Int = 1000
    @State private var maxRaises: Int = 4
    @State private var targetExploitability: Double = 1.0

    enum HandSlot {
        case oop(index: Int)
        case ip(index: Int)
    }

    var body: some View {
        TabView {
            // Main Solver Tab
            mainSolverView
                .tabItem {
                    Label("Solver", systemImage: "gamecontroller.fill")
                }

            // Scenario Debugger Tab
            ScenarioDebugView(viewModel: viewModel)
                .tabItem {
                    Label("Scenario Debugger", systemImage: "ladybug.fill")
                }
        }
    }

    private var mainSolverView: some View {
        HStack(spacing: 0) {
            // Configuration sidebar
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Title
                    HStack {
                        Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                            .font(.title3)
                            .foregroundColor(.purple)
                        Text("Configuration")
                            .font(.headline)
                            .fontWeight(.bold)
                    }

                    Divider()

                    // Blind Structure
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Blind Structure")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        Text("Small Blind: 0.5 BB")
                            .font(.caption)
                        Text("Big Blind: 1.0 BB")
                            .font(.caption)
                        Text("Initial Pot: 1.5 BB")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Divider()

                    // Stack Size
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Stack Size")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        HStack {
                            Text("Effective:")
                            TextField("", value: $effectiveStack, format: .number)
                                .frame(width: 60)
                            Text("BB")
                                .foregroundColor(.secondary)
                        }
                        .font(.caption)
                    }

                    Divider()

                    // Bet Sizing
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Bet Sizing")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        Text("Pre-Draw:")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)

                        HStack {
                            Text("Raise Size:")
                            TextField("", value: $preDrawRaiseSize, format: .number)
                                .frame(width: 40)
                            Text("BB")
                                .foregroundColor(.secondary)
                        }
                        .font(.caption)

                        Divider()
                            .padding(.vertical, 4)

                        Text("Post-Draw:")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)

                        HStack {
                            Text("Size 1:")
                            TextField("", value: $betSize1, format: .number)
                                .frame(width: 50)
                            Text("(\(Int(betSize1 * 100))% pot)")
                                .foregroundColor(.secondary)
                        }
                        .font(.caption)

                        HStack {
                            Text("Size 2:")
                            TextField("", value: $betSize2, format: .number)
                                .frame(width: 50)
                            Text("(\(Int(betSize2 * 100))% pot)")
                                .foregroundColor(.secondary)
                        }
                        .font(.caption)

                        Divider()
                            .padding(.vertical, 4)

                        HStack {
                            Text("Max Raises:")
                            TextField("", value: $maxRaises, format: .number)
                                .frame(width: 40)
                        }
                        .font(.caption)
                    }

                    Divider()

                    // CFR Settings
                    VStack(alignment: .leading, spacing: 8) {
                        Text("CFR Solver")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        HStack {
                            Text("Iterations:")
                            TextField("", value: $cfrIterations, format: .number)
                                .frame(width: 60)
                        }
                        .font(.caption)

                        HStack {
                            Text("Target Exploit:")
                            TextField("", value: $targetExploitability, format: .number)
                                .frame(width: 40)
                            Text("%")
                        }
                        .font(.caption)
                    }

                    Divider()

                    Button("Reset to Defaults") {
                        effectiveStack = 100.0
                        preDrawRaiseSize = 2.0
                        betSize1 = 0.5
                        betSize2 = 1.0
                        cfrIterations = 1000
                        maxRaises = 4
                        targetExploitability = 1.0
                    }
                    .buttonStyle(.bordered)
                    .font(.caption)
                }
                .padding()
            }
            .frame(width: 250)
            .background(Color(NSColor.controlBackgroundColor))

            Divider()

            // Main content area
            VStack(spacing: 24) {
                // Title and mode toggle
                HStack {
                    Text("2-7 Single Draw")
                        .font(.title2)
                        .fontWeight(.bold)
                    Spacer()

                    // Mode toggle
                    Toggle("Range Mode", isOn: $useRangeMode)
                        .toggleStyle(.switch)
                        .onChange(of: useRangeMode) { newValue in
                            if newValue {
                                // When switching to range mode, clear hands
                                oopHand = []
                                ipHand = []
                                oopDiscards = []
                                ipDiscards = []
                            }
                        }
                }
                .padding(.horizontal)

            if useRangeMode {
                // Range-based mode
                ScrollView {
                    VStack(spacing: 16) {
                        // OOP Range
                        Deuce7RangeSelector(range: $oopRange, position: "OOP Range")

                        // IP Range
                        Deuce7RangeSelector(range: $ipRange, position: "IP Range")
                    }
                    .padding(.horizontal)
                }
                .frame(height: 500)

                // CFR Training Progress (shown when running)
                if viewModel.isRunning {
                    VStack(spacing: 12) {
                        Text("CFR Training in Progress...")
                            .font(.headline)
                            .foregroundColor(.purple)

                        ProgressView(value: Double(viewModel.currentIteration), total: Double(cfrIterations))
                            .progressViewStyle(.linear)

                        HStack {
                            Text("Iteration: \(viewModel.currentIteration) / \(cfrIterations)")
                                .font(.caption)
                            Spacer()
                            Text("Exploitability: \(String(format: "%.4f", viewModel.currentExploitability)) BB/hand")
                                .font(.caption)
                        }
                        .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color.purple.opacity(0.1))
                    .cornerRadius(8)
                    .padding(.horizontal)
                }

                // Range mode actions
                HStack(spacing: 12) {
                    Button("Clear Ranges") {
                        oopRange = Deuce7Range()
                        ipRange = Deuce7Range()
                        oopHand = []
                        ipHand = []
                        oopDiscards = []
                        ipDiscards = []
                    }
                    .buttonStyle(.bordered)
                    .disabled(viewModel.isRunning)

                    Button("Deal Hands from Ranges") {
                        dealHandsFromRanges()
                    }
                    .buttonStyle(.bordered)
                    .disabled(viewModel.isRunning)

                    Button("Solve with CFR") {
                        solveCFR()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.isRunning)

                    Spacer()

                    if oopHand.count == 5 && ipHand.count == 5 {
                        Button("Analyze Draw") {
                            analyzeDraws()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.isRunning)
                    }
                }
                .padding(.horizontal)

                // Show dealt hands if any
                if oopHand.count == 5 || ipHand.count == 5 {
                    Divider()

                    HStack(spacing: 20) {
                        if oopHand.count == 5 {
                            VStack {
                                Text("Dealt OOP Hand")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                HStack(spacing: 4) {
                                    ForEach(oopHand) { card in
                                        CardView(card: card)
                                            .frame(width: 40, height: 56)
                                    }
                                }
                                Text(Deuce7HandEvaluator.evaluate(oopHand).description)
                                    .font(.caption2)
                                    .foregroundColor(.green)
                            }
                        }

                        if ipHand.count == 5 {
                            VStack {
                                Text("Dealt IP Hand")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                HStack(spacing: 4) {
                                    ForEach(ipHand) { card in
                                        CardView(card: card)
                                            .frame(width: 40, height: 56)
                                    }
                                }
                                Text(Deuce7HandEvaluator.evaluate(ipHand).description)
                                    .font(.caption2)
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            } else {
                // Manual card selection mode
                // OOP Hand
                handSection(
                    title: "OOP Hand",
                    hand: oopHand,
                    discards: oopDiscards,
                    color: .green,
                    onCardTap: { index in
                        selectedHandSlot = .oop(index: index)
                        showingCardPicker = true
                    },
                    onDiscardToggle: { card in
                        if oopDiscards.contains(card) {
                            oopDiscards.remove(card)
                        } else if oopDiscards.count < 3 {
                            oopDiscards.insert(card)
                        }
                    }
                )

                Divider()

                // IP Hand
                handSection(
                    title: "IP Hand",
                    hand: ipHand,
                    discards: ipDiscards,
                    color: .blue,
                    onCardTap: { index in
                        selectedHandSlot = .ip(index: index)
                        showingCardPicker = true
                    },
                    onDiscardToggle: { card in
                        if ipDiscards.contains(card) {
                            ipDiscards.remove(card)
                        } else if ipDiscards.count < 3 {
                            ipDiscards.insert(card)
                        }
                    }
                )

                Spacer()

                // Manual mode actions
                HStack(spacing: 12) {
                    Button("Clear All") {
                        oopHand = []
                        ipHand = []
                        oopDiscards = []
                        ipDiscards = []
                    }
                    .buttonStyle(.bordered)

                    Button("Deal Random Hands") {
                        dealRandomHands()
                    }
                    .buttonStyle(.bordered)

                    Spacer()

                    Button("Analyze Draw") {
                        analyzeDraws()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(oopHand.count != 5 || ipHand.count != 5)
                }
                .padding(.horizontal)
            }
            }

            // Strategy Navigator (only show when hands are dealt)
            if oopHand.count == 5 && ipHand.count == 5 {
                StrategyNavigator(
                    solverInstance: solverInstance
                )
                .frame(width: 400)
            }
        }
        .sheet(isPresented: $showingCardPicker) {
            if let slot = selectedHandSlot {
                CardPickerSheet(
                    usedCards: Set(oopHand + ipHand),
                    onSelect: { card in
                        setCard(card, for: slot)
                        showingCardPicker = false
                    },
                    onDismiss: {
                        showingCardPicker = false
                    }
                )
            }
        }
        .sheet(isPresented: $showResults) {
            CFRResultsSheet(
                results: cfrResults,
                exploitability: viewModel.currentExploitability,
                iterations: viewModel.currentIteration,
                onDismiss: {
                    showResults = false
                }
            )
        }
    }

    @ViewBuilder
    private func handSection(
        title: String,
        hand: [Card],
        discards: Set<Card>,
        color: Color,
        onCardTap: @escaping (Int) -> Void,
        onDiscardToggle: @escaping (Card) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)
                    .foregroundColor(color)

                Spacer()

                if hand.count == 5 {
                    VStack(alignment: .trailing, spacing: 2) {
                        let eval = Deuce7HandEvaluator.evaluate(hand)
                        Text(eval.description)
                            .font(.caption)
                            .foregroundColor(.secondary)

                        let preDrawClass = Deuce7HandEvaluator.classifyPreDraw(hand)
                        Text("[\(preDrawClass.rawValue)]")
                            .font(.caption2)
                            .foregroundColor(.blue)
                    }
                }
            }
            .padding(.horizontal)

            // Hand cards
            HStack(spacing: 12) {
                ForEach(0..<5) { index in
                    if index < hand.count {
                        let card = hand[index]
                        let isMarkedForDiscard = discards.contains(card)

                        VStack(spacing: 4) {
                            Button(action: { onCardTap(index) }) {
                                CardView(card: card)
                                    .frame(width: 80, height: 112)
                                    .opacity(isMarkedForDiscard ? 0.5 : 1.0)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .strokeBorder(isMarkedForDiscard ? Color.red : Color.clear, lineWidth: 3)
                                    )
                            }
                            .buttonStyle(.plain)

                            Button(action: { onDiscardToggle(card) }) {
                                HStack(spacing: 4) {
                                    Image(systemName: isMarkedForDiscard ? "xmark.circle.fill" : "circle")
                                        .font(.caption)
                                    Text(isMarkedForDiscard ? "Discard" : "Keep")
                                        .font(.caption2)
                                }
                                .foregroundColor(isMarkedForDiscard ? .red : .secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    } else {
                        Button(action: { onCardTap(index) }) {
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(Color.gray.opacity(0.3), style: StrokeStyle(lineWidth: 2, dash: [5]))
                                .frame(width: 80, height: 112)
                                .overlay(
                                    Image(systemName: "plus.circle")
                                        .font(.title)
                                        .foregroundColor(.gray.opacity(0.5))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal)

            // Draw recommendation
            if hand.count == 5 {
                let recommended = DrawStrategy.recommendedDraw(hand)
                HStack {
                    Image(systemName: "lightbulb.fill")
                        .foregroundColor(.orange)
                        .font(.caption)
                    Text("Recommended: Draw \(recommended) card\(recommended == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    if recommended == 0 {
                        Text("(Stand Pat)")
                            .font(.caption2)
                            .foregroundColor(.green)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 4)
            }
        }
    }

    // MARK: - Helper Methods

    private func setCard(_ card: Card, for slot: HandSlot) {
        switch slot {
        case .oop(let index):
            if index >= oopHand.count {
                oopHand.append(card)
            } else {
                oopHand[index] = card
            }
        case .ip(let index):
            if index >= ipHand.count {
                ipHand.append(card)
            } else {
                ipHand[index] = card
            }
        }
    }

    private func dealRandomHands() {
        var deck = Card.allCards.shuffled()

        oopHand = Array(deck.prefix(5))
        deck.removeFirst(5)

        ipHand = Array(deck.prefix(5))

        oopDiscards = []
        ipDiscards = []
    }

    private func dealHandsFromRanges() {
        // Sample OOP hand from range
        if let sampledHand = oopRange.sampleHand() {
            oopHand = sampledHand
        } else {
            // If range is empty, deal random hand
            oopHand = Array(Card.allCards.shuffled().prefix(5))
        }

        // Sample IP hand from range (excluding OOP cards)
        if let sampledHand = ipRange.sampleHand(excludeCards: Set(oopHand)) {
            ipHand = sampledHand
        } else {
            // If range is empty or no valid hand, deal random hand
            let availableCards = Card.allCards.filter { !oopHand.contains($0) }
            ipHand = Array(availableCards.shuffled().prefix(5))
        }

        oopDiscards = []
        ipDiscards = []
    }

    private func analyzeDraws() {
        print("\n=== 2-7 Single Draw Analysis ===")
        print("\nOOP Hand: \(oopHand.map { $0.notation }.joined(separator: " "))")
        print("Evaluation: \(Deuce7HandEvaluator.evaluate(oopHand).description)")
        let oopPreDrawClass = Deuce7HandEvaluator.classifyPreDraw(oopHand)
        let oopPreDrawInfo = Deuce7PreDrawClass.get(oopPreDrawClass)
        print("Pre-Draw Class: \(oopPreDrawClass.rawValue)")
        print("  → \(oopPreDrawInfo.description)")
        print("  → Planned draw: \(oopPreDrawInfo.plannedDrawCount) card\(oopPreDrawInfo.plannedDrawCount == 1 ? "" : "s")")
        print("Discarding: \(oopDiscards.map { $0.notation }.joined(separator: " "))")

        print("\nIP Hand: \(ipHand.map { $0.notation }.joined(separator: " "))")
        print("Evaluation: \(Deuce7HandEvaluator.evaluate(ipHand).description)")
        let ipPreDrawClass = Deuce7HandEvaluator.classifyPreDraw(ipHand)
        let ipPreDrawInfo = Deuce7PreDrawClass.get(ipPreDrawClass)
        print("Pre-Draw Class: \(ipPreDrawClass.rawValue)")
        print("  → \(ipPreDrawInfo.description)")
        print("  → Planned draw: \(ipPreDrawInfo.plannedDrawCount) card\(ipPreDrawInfo.plannedDrawCount == 1 ? "" : "s")")
        print("Discarding: \(ipDiscards.map { $0.notation }.joined(separator: " "))")

        // Calculate current equity
        let tree = DrawPokerGameTree(initialPot: 10, effectiveStack: 100)
        let currentEquity = tree.calculateEquity(hand1: oopHand, hand2: ipHand)
        print("\nCurrent Equity (before draw): \(Int(currentEquity * 100))%")

        // Simulate draw equity
        if !oopDiscards.isEmpty || !ipDiscards.isEmpty {
            let drawEquity = tree.simulateDrawEquity(
                hand: oopHand,
                discards: Array(oopDiscards),
                opponentHand: ipHand,
                opponentDiscards: Array(ipDiscards),
                simulations: 10000
            )
            print("Equity after draw: \(Int(drawEquity * 100))%")
        }

        print("\n================================\n")
    }

    private func solveCFR() {
        viewModel.isRunning = true
        showResults = false

        // Run CFR in background
        Task {
            let solver = DrawPokerCFRSolver(
                smallBlind: 0.5,
                bigBlind: 1.0,
                ante: 0.0,
                effectiveStack: Float(effectiveStack),
                preDrawRaiseSize: Float(preDrawRaiseSize),
                postDrawBetSizes: [Float(betSize1), Float(betSize2)],
                maxRaises: maxRaises
            )

            print("\n=== Starting CFR Training ===")
            print("Game Configuration:")
            print("  Initial Pot: \(initialPot)")
            print("  Effective Stack: \(effectiveStack)")
            print("  Bet Sizes: \(betSize1)x, \(betSize2)x")
            print("  Max Raises: \(maxRaises)")
            print("  CFR Iterations: \(cfrIterations)")
            print("OOP Range: \(oopRange.totalCombos) combos (\(String(format: "%.2f%%", oopRange.rangePercentage)))")
            print("IP Range: \(ipRange.totalCombos) combos (\(String(format: "%.2f%%", ipRange.rangePercentage)))")

            // Reset progress tracking
            await MainActor.run {
                viewModel.currentIteration = 0
                viewModel.currentExploitability = 0.0
            }

            // Train with configured iterations and progress callback
            solver.train(iterations: cfrIterations, ranges: (oop: oopRange, ip: ipRange)) { iteration, exploitability in
                DispatchQueue.main.async {
                    viewModel.currentIteration = iteration
                    viewModel.currentExploitability = exploitability
                }
            }

            // Get results
            let results = solver.exportResults()
            let finalExploitability = solver.exploitability

            await MainActor.run {
                cfrResults = results
                showResults = true
                viewModel.isRunning = false
                viewModel.currentExploitability = finalExploitability  // Update with final value
                solverInstance = solver
                print(results)
            }
        }
    }
}

// MARK: - Card View Component

@available(macOS 13.0, *)
struct CardView: View {
    let card: Card

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white)
                .shadow(radius: 2)

            VStack(spacing: 4) {
                Text(card.rank.symbol)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.primary)
                Text(card.suit.symbol)
                    .font(.system(size: 36))
                    .foregroundColor(card.suit.color)
            }
        }
    }
}

// MARK: - Card Picker Sheet

@available(macOS 13.0, *)
struct CardPickerSheet: View {
    let usedCards: Set<Card>
    let onSelect: (Card) -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text("Select a Card")
                    .font(.title2)
                    .fontWeight(.bold)
                Spacer()
                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding()

            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(70), spacing: 8), count: 13), spacing: 8) {
                    ForEach(Card.allCards) { card in
                        let isUsed = usedCards.contains(card)
                        Button(action: {
                            if !isUsed {
                                onSelect(card)
                            }
                        }) {
                            CardView(card: card)
                                .frame(width: 60, height: 84)
                                .opacity(isUsed ? 0.3 : 1.0)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .strokeBorder(isUsed ? Color.red : Color.clear, lineWidth: 2)
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(isUsed)
                    }
                }
                .padding()
            }
        }
        .frame(width: 1000, height: 600)
    }
}

// MARK: - CFR Results Sheet

@available(macOS 13.0, *)
struct CFRResultsSheet: View {
    let results: String
    let exploitability: Float
    let iterations: Int
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Text("CFR Training Results")
                    .font(.title2)
                    .fontWeight(.bold)
                Spacer()
                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding()

            // Summary metrics
            VStack(spacing: 12) {
                HStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Iterations")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(iterations)")
                            .font(.title3)
                            .fontWeight(.bold)
                    }

                    Divider()
                        .frame(height: 40)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Final Exploitability")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(String(format: "%.4f", exploitability)) BB/hand")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(exploitability < 0.01 ? .green : (exploitability < 0.1 ? .orange : .red))
                    }
                }
                .padding()
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)
            }
            .padding(.horizontal)

            ScrollView {
                Text(results)
                    .font(.system(.body, design: .monospaced))
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)
            .padding(.horizontal)

            HStack {
                Button("Copy Results") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(results, forType: .string)
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("Close") {
                    onDismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .frame(width: 800, height: 600)
    }
}

// MARK: - Strategy Navigator

@available(macOS 13.0, *)
struct StrategyNavigator: View {
    let solverInstance: DrawPokerCFRSolver?

    @State private var currentNode: GameTreeNode = GameTreeNode.root
    @State private var actionHistory: [ActionHistoryItem] = []
    @State private var expandedHandClass: Deuce7PreDrawClassId? = nil

    struct ActionHistoryItem: Identifiable {
        let id = UUID()
        let action: String
        let player: String
    }

    struct GameTreeNode {
        let round: Int  // 1 = pre-draw, 2 = draw, 3 = post-draw
        let player: String  // "OOP" or "IP"
        let history: [DrawPokerCFRSolver.InfoSet.Action]

        static let root = GameTreeNode(round: 1, player: "IP", history: [])
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "arrow.triangle.branch")
                    .font(.title3)
                    .foregroundColor(.purple)
                Text("Game Tree")
                    .font(.headline)
                Spacer()
                if !actionHistory.isEmpty {
                    Button("Reset") {
                        currentNode = .root
                        actionHistory = []
                    }
                    .buttonStyle(.borderless)
                    .font(.caption)
                }
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))

            Divider()

            // Current node info
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(roundName(currentNode.round))
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Spacer()
                    Text("To Act: \(currentNode.player)")
                        .font(.caption)
                        .foregroundColor(currentNode.player == "OOP" ? .green : .blue)
                }

                if !actionHistory.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 4) {
                            ForEach(actionHistory) { item in
                                HStack(spacing: 2) {
                                    Text(item.player)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                    Text(item.action)
                                        .font(.caption)
                                        .fontWeight(.medium)
                                }
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.gray.opacity(0.2))
                                .cornerRadius(4)
                            }
                        }
                    }
                }
            }
            .padding()

            Divider()

            // Available actions
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Available Actions")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)

                    ForEach(availableActions(), id: \.self) { action in
                        actionButton(action)
                    }

                    Divider()
                        .padding(.vertical, 8)

                    // Strategy table for each hand category
                    Text("Strategy by Hand Class")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)

                    strategyTable()
                }
                .padding(.vertical)
            }
        }
        .background(Color(NSColor.windowBackgroundColor))
    }

    private func roundName(_ round: Int) -> String {
        switch round {
        case 1: return "Pre-Draw Betting"
        case 2: return "Draw Phase"
        case 3: return "Post-Draw Betting"
        default: return "Unknown"
        }
    }

    private func availableActions() -> [DrawPokerCFRSolver.InfoSet.Action] {
        if currentNode.round == 2 {
            // Draw phase
            return [.draw(0), .draw(1), .draw(2), .draw(3)]
        } else {
            // Betting round - filter out draw actions from history
            let bettingActions = currentNode.history.filter {
                if case .draw = $0 { return false }
                return true
            }
            let lastBettingAction = bettingActions.last

            if lastBettingAction == nil {
                // Start of betting round - can only check or bet (no fold!)
                return [.check, .bet]
            } else if lastBettingAction == .check {
                // After opponent checks - can check back or bet
                return [.check, .bet]
            } else if lastBettingAction == .bet || lastBettingAction == .raise {
                return [.fold, .call, .raise]
            }
            return [.check]
        }
    }

    @ViewBuilder
    private func actionButton(_ action: DrawPokerCFRSolver.InfoSet.Action) -> some View {
        Button(action: {
            takeAction(action)
        }) {
            HStack {
                actionIcon(action)
                Text(actionLabel(action))
                    .font(.body)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
        .padding(.horizontal)
    }

    private func actionIcon(_ action: DrawPokerCFRSolver.InfoSet.Action) -> some View {
        let (icon, color): (String, Color) = {
            switch action {
            case .check: return ("hand.raised", .gray)
            case .bet: return ("dollarsign.circle", .orange)
            case .call: return ("phone.circle", .blue)
            case .raise: return ("arrow.up.circle", .red)
            case .fold: return ("xmark.circle", .gray)
            case .draw(let n):
                return ("arrow.triangle.2.circlepath", n == 0 ? .green : .purple)
            }
        }()

        return Image(systemName: icon)
            .foregroundColor(color)
    }

    private func actionLabel(_ action: DrawPokerCFRSolver.InfoSet.Action) -> String {
        switch action {
        case .check: return "Check"
        case .bet: return "Bet"
        case .call: return "Call"
        case .raise: return "Raise"
        case .fold: return "Fold"
        case .draw(let n): return n == 0 ? "Stand Pat" : "Draw \(n)"
        }
    }

    private func takeAction(_ action: DrawPokerCFRSolver.InfoSet.Action) {
        var newHistory = currentNode.history
        newHistory.append(action)

        actionHistory.append(ActionHistoryItem(
            action: actionLabel(action),
            player: currentNode.player
        ))

        // Determine next round and player
        let (nextRound, nextPlayer) = getNextState(currentRound: currentNode.round, history: newHistory)

        currentNode = GameTreeNode(
            round: nextRound,
            player: nextPlayer,
            history: newHistory
        )
    }

    private func getNextState(currentRound: Int, history: [DrawPokerCFRSolver.InfoSet.Action]) -> (Int, String) {
        let last = history.last

        // Check if entering draw phase
        if currentRound == 1 {
            // Check-check or call ends pre-draw betting
            if history.count >= 2 {
                let recent = history.suffix(2)
                if recent == [.check, .check] ||
                   (recent.first == .bet && recent.last == .call) ||
                   (recent.first == .raise && recent.last == .call) {
                    return (2, "OOP")  // Enter draw phase, OOP draws first
                }
            }
        }

        // In draw phase
        if currentRound == 2 {
            let drawCount = history.filter { if case .draw = $0 { return true }; return false }.count
            if drawCount == 1 {
                return (2, "IP")  // IP's turn to draw
            } else if drawCount >= 2 {
                return (3, "OOP")  // Post-draw betting, OOP acts first
            }
        }

        // Toggle player in same round (pre-draw betting)
        let nextPlayer = currentNode.player == "IP" ? "OOP" : "IP"
        return (currentRound, nextPlayer)
    }

    @ViewBuilder
    private func strategyTable() -> some View {
        VStack(spacing: 8) {
            // Get all hand classes
            let handClasses = Deuce7PreDrawClassId.allCases

            ForEach(handClasses, id: \.self) { handClass in
                strategyRow(for: handClass)
            }
        }
        .padding(.horizontal)
    }

    @ViewBuilder
    private func strategyRow(for handClass: Deuce7PreDrawClassId) -> some View {
        Button(action: {
            if expandedHandClass == handClass {
                expandedHandClass = nil
            } else {
                expandedHandClass = handClass
            }
        }) {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(handClass.rawValue)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    Spacer()
                    Image(systemName: expandedHandClass == handClass ? "chevron.down" : "chevron.right")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                if let solver = solverInstance {
                    let strategy = getStrategy(solver: solver, handClass: handClass)

                    HStack(spacing: 4) {
                        ForEach(Array(strategy.enumerated()), id: \.offset) { index, freq in
                            VStack(spacing: 2) {
                                Text(freq.action)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                Text("\(Int(freq.frequency * 100))%")
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                            .background(freq.frequency > 0.5 ? Color.green.opacity(0.2) : Color.gray.opacity(0.1))
                            .cornerRadius(4)
                        }
                    }
                } else {
                    Text("Run CFR solver to see strategies")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .italic()
                }

                // Show example hand when expanded
                if expandedHandClass == handClass {
                    Divider()
                        .padding(.vertical, 4)

                    exampleHandView(for: handClass)
                }
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .background(expandedHandClass == handClass ? Color.blue.opacity(0.1) : Color(NSColor.controlBackgroundColor).opacity(0.5))
            .cornerRadius(6)
        }
        .buttonStyle(.plain)
    }

    private func getStrategy(solver: DrawPokerCFRSolver, handClass: Deuce7PreDrawClassId) -> [(action: String, frequency: Float)] {
        let actions = availableActions()

        // Query the solver for this hand class at current node
        let frequencies = solver.queryStrategy(handClass: handClass, history: currentNode.history)

        // Ensure we have the right number of frequencies
        guard frequencies.count == actions.count else {
            // Fallback to uniform if mismatch
            let uniform = 1.0 / Float(actions.count)
            return actions.map { action in
                (action: actionLabel(action), frequency: uniform)
            }
        }

        // Return action-frequency pairs
        return zip(actions, frequencies).map { action, freq in
            (action: actionLabel(action), frequency: freq)
        }
    }

    // MARK: - Example Hand Display

    @ViewBuilder
    private func exampleHandView(for handClass: Deuce7PreDrawClassId) -> some View {
        let exampleHand = getExampleHand(for: handClass)
        let discardIndices = getDiscardIndices(for: handClass, hand: exampleHand)

        VStack(alignment: .leading, spacing: 6) {
            Text("Example Hand:")
                .font(.caption2)
                .foregroundColor(.secondary)

            HStack(spacing: 4) {
                ForEach(Array(exampleHand.enumerated()), id: \.offset) { index, card in
                    let shouldDiscard = discardIndices.contains(index)
                    cardMiniView(card: card, shouldDiscard: shouldDiscard)
                }
            }

            if !discardIndices.isEmpty {
                Text("Red border = discard")
                    .font(.caption2)
                    .foregroundColor(.red)
                    .italic()
            }
        }
    }

    @ViewBuilder
    private func cardMiniView(card: Card, shouldDiscard: Bool) -> some View {
        VStack(spacing: 2) {
            Text(card.rank.symbol)
                .font(.caption)
                .fontWeight(.bold)
            Text(card.suit.symbol)
                .font(.caption2)
        }
        .foregroundColor(card.suit.color)
        .frame(width: 28, height: 36)
        .background(Color.white)
        .cornerRadius(4)
        .overlay(
            RoundedRectangle(cornerRadius: 4)
                .stroke(shouldDiscard ? Color.red : Color.gray.opacity(0.3), lineWidth: shouldDiscard ? 2 : 1)
        )
    }

    private func getExampleHand(for handClass: Deuce7PreDrawClassId) -> [Card] {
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

    private func getDiscardIndices(for handClass: Deuce7PreDrawClassId, hand: [Card]) -> Set<Int> {
        // Return which cards to discard (by index)
        switch handClass {
        // PAT HANDS - stand pat
        case .pat7Premium, .pat7Smooth, .pat8Smooth, .pat8Rough,
             .pat9Smooth, .pat9Rough, .pat10Smooth, .pat10Rough,
             .patJSnow, .patQSnow, .patKSnow, .patTrash:
            return []  // Stand pat, discard nothing

        // 1-CARD DRAWS
        case .draw1To7Smooth, .draw1To7Rough,
             .draw1To8Smooth, .draw1To8Rough,
             .draw1To9Smooth, .draw1To9Rough:
            // Discard the highest card
            let sorted = hand.enumerated().sorted { $0.element.deuce7Value > $1.element.deuce7Value }
            return [sorted[0].offset]

        // 2-CARD DRAWS
        case .draw2To7or8, .draw2To9, .draw2Weak:
            // Discard 2 highest cards
            let sorted = hand.enumerated().sorted { $0.element.deuce7Value > $1.element.deuce7Value }
            return [sorted[0].offset, sorted[1].offset]

        // 3-CARD DRAWS
        case .draw3Keep2Low, .draw3Keep2Mid:
            // Discard 3 highest cards
            let sorted = hand.enumerated().sorted { $0.element.deuce7Value > $1.element.deuce7Value }
            return [sorted[0].offset, sorted[1].offset, sorted[2].offset]

        // 4-CARD DRAWS
        case .draw4:
            // Discard 4 highest cards
            let sorted = hand.enumerated().sorted { $0.element.deuce7Value > $1.element.deuce7Value }
            return [sorted[0].offset, sorted[1].offset, sorted[2].offset, sorted[3].offset]

        // PAIRS AND TRASH
        case .pairLow, .pairHigh:
            // For pairs, break the pair and draw 3
            let ranks = hand.map { $0.deuce7Value }
            let rankCounts = Dictionary(grouping: ranks, by: { $0 }).mapValues { $0.count }
            if let pairRank = rankCounts.first(where: { $0.value == 2 })?.key {
                let nonPairIndices = hand.enumerated().filter { $0.element.deuce7Value != pairRank }.map { $0.offset }
                let sorted = nonPairIndices.sorted { hand[$0].deuce7Value > hand[$1].deuce7Value }
                return Set(sorted)
            }
            return []

        case .trash:
            // Discard all 5 cards
            return Set(0..<5)
        }
    }
}

// MARK: - Preview

@available(macOS 13.0, *)
struct DrawPokerView_Previews: PreviewProvider {
    static var previews: some View {
        DrawPokerView(viewModel: PokerSolverViewModel())
            .frame(width: 800, height: 700)
    }
}
