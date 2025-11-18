import SwiftUI

// MARK: - Main Poker Solver View (with Game Selection)

@available(macOS 13.0, *)
struct PokerSolverView: View {
    @ObservedObject var viewModel: PokerSolverViewModel

    var body: some View {
        ZStack {
            if viewModel.showGameSelection {
                GameSelectionView(selectedVariant: $viewModel.selectedGameVariant)
                    .transition(.opacity)
            } else {
                PokerSolverMainView(viewModel: viewModel)
                    .transition(.opacity)
            }
        }
        .onChange(of: viewModel.selectedGameVariant) { newVariant in
            if let variant = newVariant {
                viewModel.gameVariant = variant
            }
        }
        .animation(.easeInOut(duration: 0.3), value: viewModel.showGameSelection)
    }
}

// MARK: - Main Solver Interface

@available(macOS 13.0, *)
struct PokerSolverMainView: View {
    @ObservedObject var viewModel: PokerSolverViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Ultra-compact top bar
            HStack(spacing: 12) {
                Button(action: {
                    viewModel.selectedGameVariant = nil
                    viewModel.hasResults = false
                }) {
                    HStack(spacing: 3) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 9))
                        Text("Change")
                            .font(.system(size: 10))
                    }
                }
                .buttonStyle(.borderless)
                .controlSize(.mini)

                Divider()
                    .frame(height: 12)

                HStack(spacing: 6) {
                    Image(systemName: variantIcon)
                        .foregroundColor(variantColor)
                        .font(.system(size: 11))
                    Text(viewModel.gameVariant.rawValue)
                        .font(.system(size: 11))
                        .fontWeight(.medium)
                }
                .foregroundColor(.secondary)

                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(Color(NSColor.controlBackgroundColor).opacity(0.5))

            Divider()

            // Main content
            if viewModel.gameVariant.config.gameType == .draw {
                // Draw poker: full screen, no split view
                DrawPokerView(viewModel: viewModel)
            } else {
                // Other games: split view with results panel
                HSplitView {
                    // Left Panel: Setup
                    ScrollView {
                        VStack(spacing: 20) {
                            // Board input (only for flop games)
                            if viewModel.gameVariant.config.gameType == .flop {
                                BoardInputView(viewModel: viewModel)
                            }

                            // OOP Range
                            RangeSelector(
                                range: $viewModel.oopRange,
                                position: "OOP (Out of Position)"
                            )

                            // IP Range
                            RangeSelector(
                                range: $viewModel.ipRange,
                                position: "IP (In Position)"
                            )

                            // Game configuration
                            GameConfigView(viewModel: viewModel)

                            // Betting tree configuration
                            BettingTreeConfigView(viewModel: viewModel)

                            Spacer(minLength: 20)

                            // Solve button
                            VStack(spacing: 10) {
                                Button(action: { viewModel.solve() }) {
                                    HStack {
                                        Image(systemName: viewModel.isRunning ? "stop.fill" : "play.fill")
                                        Text(viewModel.isRunning ? "Stop Solving" : "Start Solving")
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.large)
                                .disabled(!viewModel.canSolve)

                                if !viewModel.canSolve {
                                    if viewModel.gameVariant.config.gameType == .flop {
                                        Text("Please select at least 3 board cards")
                                            .font(.caption)
                                            .foregroundColor(.red)
                                    } else {
                                        Text("Ready to solve")
                                            .font(.caption)
                                            .foregroundColor(.green)
                                    }
                                }
                            }
                        }
                        .padding()
                    }
                    .frame(minWidth: 450, idealWidth: 500, maxWidth: 600)

                    // Right Panel: Results
                    ResultsView(viewModel: viewModel)
                        .frame(minWidth: 600)
                }
            }
        }
    }

    private var variantIcon: String {
        switch viewModel.gameVariant {
        case .nlhe: return "suit.heart.fill"
        case .plo, .plo5: return "square.grid.2x2.fill"
        case .shortDeck: return "chart.line.uptrend.xyaxis"
        case .deuce7Single, .deuce7Triple: return "arrow.triangle.2.circlepath.circle.fill"
        }
    }

    private var variantColor: Color {
        switch viewModel.gameVariant {
        case .nlhe: return .blue
        case .plo, .plo5: return .green
        case .shortDeck: return .orange
        case .deuce7Single, .deuce7Triple: return .purple
        }
    }
}

// MARK: - Game Configuration

@available(macOS 13.0, *)
struct GameConfigView: View {
    @ObservedObject var viewModel: PokerSolverViewModel

    var body: some View {
        GroupBox("Game Configuration") {
            Form {
                HStack {
                    Text("Starting Pot:")
                        .frame(width: 120, alignment: .leading)
                    TextField("", value: $viewModel.startingPot, format: .number)
                        .frame(width: 80)
                    Text("BB")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text("Effective Stack:")
                        .frame(width: 120, alignment: .leading)
                    TextField("", value: $viewModel.effectiveStack, format: .number)
                        .frame(width: 80)
                    Text("BB")
                        .foregroundColor(.secondary)
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Max Iterations:")
                            .frame(width: 120, alignment: .leading)
                        TextField("", value: $viewModel.maxIterations, format: .number)
                            .frame(width: 80)
                        Spacer()
                    }
                    Slider(
                        value: Binding(
                            get: { Double(viewModel.maxIterations) },
                            set: { viewModel.maxIterations = Int($0) }
                        ),
                        in: 100...20000,
                        step: 100
                    )
                    HStack {
                        Text("100")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("Quick: 1K")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("Standard: 5K")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("Production: 20K")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Target Exploit:")
                            .frame(width: 120, alignment: .leading)
                        TextField("", value: $viewModel.targetExploitability, format: .number)
                            .frame(width: 80)
                        Text("%")
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    Slider(
                        value: $viewModel.targetExploitability,
                        in: 0.1...5.0,
                        step: 0.1
                    )
                    HStack {
                        Text("0.1% (Tight)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("1.0% (Standard)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("5.0% (Loose)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .formStyle(.grouped)
            .padding(.vertical, 8)
        }
    }
}

// MARK: - Betting Tree Configuration

@available(macOS 13.0, *)
struct BettingTreeConfigView: View {
    @ObservedObject var viewModel: PokerSolverViewModel
    @State private var isExpanded: Bool = false

    var body: some View {
        GroupBox("Betting Tree") {
            VStack(alignment: .leading, spacing: 12) {
                // Toggle to expand/collapse
                Button(action: { isExpanded.toggle() }) {
                    HStack {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.caption)
                        Text(isExpanded ? "Hide Details" : "Show Details")
                            .font(.subheadline)
                        Spacer()
                        Toggle("Allow Raises", isOn: $viewModel.allowRaises)
                            .toggleStyle(.switch)
                            .labelsHidden()
                        Text("Allow Raises")
                            .font(.caption)
                    }
                }
                .buttonStyle(.plain)

                if isExpanded {
                    Divider()

                    // Flop
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Flop")
                            .font(.headline)
                        BetSizeEditor(
                            label: "Bet Sizes:",
                            sizes: $viewModel.flopBetSizes,
                            placeholder: "0.33, 0.5, 0.75"
                        )
                        if viewModel.allowRaises {
                            BetSizeEditor(
                                label: "Raise Sizes:",
                                sizes: $viewModel.flopRaiseSizes,
                                placeholder: "0.5, 1.0"
                            )
                        }
                    }

                    Divider()

                    // Turn
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Turn")
                            .font(.headline)
                        BetSizeEditor(
                            label: "Bet Sizes:",
                            sizes: $viewModel.turnBetSizes,
                            placeholder: "0.5, 0.75, 1.0"
                        )
                        if viewModel.allowRaises {
                            BetSizeEditor(
                                label: "Raise Sizes:",
                                sizes: $viewModel.turnRaiseSizes,
                                placeholder: "0.75, 1.0"
                            )
                        }
                    }

                    Divider()

                    // River
                    VStack(alignment: .leading, spacing: 8) {
                        Text("River")
                            .font(.headline)
                        BetSizeEditor(
                            label: "Bet Sizes:",
                            sizes: $viewModel.riverBetSizes,
                            placeholder: "0.5, 1.0, 1.5"
                        )
                        if viewModel.allowRaises {
                            BetSizeEditor(
                                label: "Raise Sizes:",
                                sizes: $viewModel.riverRaiseSizes,
                                placeholder: "1.0, 1.5"
                            )
                        }
                    }

                    Text("Sizes are pot fractions (e.g., 0.5 = 50% pot, 1.0 = pot-sized)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.top, 4)
                }
            }
            .padding(.vertical, 8)
        }
    }
}

@available(macOS 13.0, *)
struct BetSizeEditor: View {
    let label: String
    @Binding var sizes: [Float]
    let placeholder: String

    var body: some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.subheadline)
                .frame(width: 90, alignment: .leading)

            VStack(alignment: .leading, spacing: 4) {
                TextField(placeholder, text: Binding(
                    get: {
                        sizes.map { String(format: "%.2f", $0) }.joined(separator: ", ")
                    },
                    set: { newValue in
                        let parsed = newValue.split(separator: ",")
                            .compactMap { Float($0.trimmingCharacters(in: .whitespaces)) }
                        if !parsed.isEmpty {
                            sizes = parsed
                        }
                    }
                ))
                .textFieldStyle(.roundedBorder)
                .font(.system(.body, design: .monospaced))

                // Quick chips
                HStack(spacing: 4) {
                    ForEach(sizes, id: \.self) { size in
                        Text(String(format: "%.0f%%", size * 100))
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.2))
                            .cornerRadius(4)
                    }
                }
            }
        }
    }
}

// MARK: - Results View

@available(macOS 13.0, *)
struct ResultsView: View {
    @ObservedObject var viewModel: PokerSolverViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Progress indicator
            if viewModel.isRunning || viewModel.hasResults {
                ProgressBar(viewModel: viewModel)
                    .padding()
            }

            // Results tabs
            if viewModel.hasResults {
                TabView {
                    StrategyOverviewView(viewModel: viewModel)
                        .tabItem {
                            Label("Overview", systemImage: "chart.bar.fill")
                        }

                    StrategyDetailView(viewModel: viewModel)
                        .tabItem {
                            Label("Details", systemImage: "list.bullet")
                        }

                    PerformanceView(viewModel: viewModel)
                        .tabItem {
                            Label("Performance", systemImage: "chart.line.uptrend.xyaxis")
                        }
                }
            } else {
                // Empty state
                VStack(spacing: 20) {
                    if viewModel.gameVariant.config.gameType == .draw {
                        // Draw poker empty state
                        Image(systemName: "arrow.triangle.2.circlepath.circle")
                            .font(.system(size: 80))
                            .foregroundColor(.purple.opacity(0.3))

                        Text("2-7 Draw Poker Analysis")
                            .font(.title)
                            .foregroundColor(.secondary)

                        VStack(spacing: 8) {
                            Text("Use Range Mode to:")
                                .font(.headline)
                                .foregroundColor(.secondary)

                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                    Text("Configure OOP and IP ranges")
                                }
                                HStack {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                    Text("Sample hands from distributions")
                                }
                                HStack {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                    Text("Analyze draw equity")
                                }
                            }
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(12)
                    } else {
                        // Standard solver empty state
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 80))
                            .foregroundColor(.gray.opacity(0.3))

                        Text("Poker GTO Solver")
                            .font(.title)
                            .foregroundColor(.secondary)

                        Text("Configure the board and ranges, then click \"Start Solving\"")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

// MARK: - Progress Bar

@available(macOS 13.0, *)
struct ProgressBar: View {
    @ObservedObject var viewModel: PokerSolverViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Solving...")
                    .font(.headline)
                Spacer()
                if viewModel.isRunning {
                    ProgressView()
                        .scaleEffect(0.7)
                        .frame(width: 20, height: 20)
                } else {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                }
            }

            ProgressView(value: viewModel.solveProgress)
                .progressViewStyle(.linear)

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Iteration: \(viewModel.currentIteration) / \(viewModel.maxIterations)")
                        .font(.caption)
                    Text("Speed: \(String(format: "%.0f", viewModel.iterationsPerSecond)) iter/s")
                        .font(.caption)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Exploitability: \(String(format: "%.3f%%", viewModel.currentExploitability))")
                        .font(.caption)
                    Text("Target: \(String(format: "%.3f%%", viewModel.targetExploitability))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

// MARK: - Strategy Overview

@available(macOS 13.0, *)
struct StrategyOverviewView: View {
    @ObservedObject var viewModel: PokerSolverViewModel
    @State private var viewMode: OverviewMode = .table
    @State private var sortBy: SortOption = .hand
    @State private var filterAction: ActionType? = nil

    enum OverviewMode: String, CaseIterable, Identifiable {
        case table = "Table"
        case heatmap = "Heatmap"
        var id: String { rawValue }
    }

    enum SortOption: String, CaseIterable, Identifiable {
        case hand = "Hand"
        case ev = "EV"
        case checkFreq = "Check %"
        case betFreq = "Bet %"
        var id: String { rawValue }
    }

    var currentStrategies: [HandStrategy] {
        viewModel.oopStrategies + viewModel.ipStrategies
    }

    var currentPosition: String {
        guard !viewModel.gameNodes.isEmpty,
              viewModel.currentNodeIndex < viewModel.gameNodes.count else {
            return "OOP"
        }
        return viewModel.gameNodes[viewModel.currentNodeIndex].position == .oop ? "OOP" : "IP"
    }

    var body: some View {
        if currentStrategies.isEmpty {
            VStack(spacing: 20) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 60))
                    .foregroundColor(.gray.opacity(0.3))
                Text("Run the solver to see strategy visualization")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 0) {
                // Game tree navigator
                if !viewModel.gameNodes.isEmpty {
                    GameTreeNavigator(viewModel: viewModel)
                }

                // Toolbar
                HStack {
                    // Current position indicator
                    HStack {
                        Text("\(currentPosition) to act")
                            .font(.headline)
                            .foregroundColor(.blue)
                    }
                    .frame(width: 150)

                    Spacer().frame(width: 20)

                    Picker("View", selection: $viewMode) {
                        ForEach(OverviewMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 200)

                    Spacer()

                    if viewMode == .table {
                        Menu("Sort: \(sortBy.rawValue)") {
                            ForEach(SortOption.allCases) { option in
                                Button(option.rawValue) {
                                    sortBy = option
                                }
                            }
                        }
                        .frame(width: 120)

                        Menu {
                            Button("All Actions") { filterAction = nil }
                            Divider()
                            ForEach(ActionType.allCases) { action in
                                Button(action.name) {
                                    filterAction = action
                                }
                            }
                        } label: {
                            HStack {
                                Text("Filter:")
                                if let action = filterAction {
                                    Circle()
                                        .fill(action.color)
                                        .frame(width: 8, height: 8)
                                    Text(action.name)
                                } else {
                                    Text("All")
                                }
                            }
                        }
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.1))

                // Content
                if viewMode == .table {
                    StrategyTableView(
                        strategies: sortedStrategies(),
                        filterAction: filterAction
                    )
                } else {
                    StrategyHeatmapView(strategies: currentStrategies)
                }
            }
        }
    }

    private func sortedStrategies() -> [HandStrategy] {
        let sorted = currentStrategies.sorted { lhs, rhs in
            switch sortBy {
            case .hand:
                return lhs.handType.notation < rhs.handType.notation
            case .ev:
                return lhs.totalEV > rhs.totalEV
            case .checkFreq:
                return (lhs.frequencies[.check] ?? 0) > (rhs.frequencies[.check] ?? 0)
            case .betFreq:
                return (lhs.frequencies[.bet] ?? 0) > (rhs.frequencies[.bet] ?? 0)
            }
        }
        return sorted
    }
}

// MARK: - Strategy Table View

@available(macOS 13.0, *)
struct StrategyTableView: View {
    let strategies: [HandStrategy]
    let filterAction: ActionType?

    var body: some View {
        Table(strategies) {
            TableColumn("Hand") { strategy in
                HStack {
                    Text(strategy.handType.notation)
                        .font(.system(.body, design: .monospaced))
                        .bold()
                        .foregroundColor(handColor(strategy.handType))
                }
            }
            .width(60)

            TableColumn("EV") { strategy in
                Text(String(format: "%.3f", strategy.totalEV))
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(strategy.totalEV > 0 ? .green : (strategy.totalEV < 0 ? .red : .secondary))
            }
            .width(70)

            TableColumn("Check") { strategy in
                FrequencyCell(
                    frequency: strategy.frequencies[.check] ?? 0,
                    color: ActionType.check.color
                )
            }
            .width(80)

            TableColumn("Call") { strategy in
                FrequencyCell(
                    frequency: strategy.frequencies[.call] ?? 0,
                    color: ActionType.call.color
                )
            }
            .width(80)

            TableColumn("Bet") { strategy in
                FrequencyCell(
                    frequency: strategy.frequencies[.bet] ?? 0,
                    color: ActionType.bet.color
                )
            }
            .width(80)

            TableColumn("Raise") { strategy in
                FrequencyCell(
                    frequency: strategy.frequencies[.raise] ?? 0,
                    color: ActionType.raise.color
                )
            }
            .width(80)

            TableColumn("Fold") { strategy in
                FrequencyCell(
                    frequency: strategy.frequencies[.fold] ?? 0,
                    color: ActionType.fold.color
                )
            }
            .width(80)

            TableColumn("Strategy") { strategy in
                StrategyBar(frequencies: strategy.frequencies)
            }
            .width(ideal: 200)
        }
    }

    private func handColor(_ handType: HandType) -> Color {
        switch handType.category {
        case .pair: return .green
        case .suited: return .blue
        case .offsuit: return .red
        }
    }
}

// MARK: - Frequency Cell

@available(macOS 13.0, *)
struct FrequencyCell: View {
    let frequency: Float
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            Rectangle()
                .fill(color.opacity(Double(frequency)))
                .frame(width: 30, height: 12)
                .cornerRadius(2)
            Text(String(format: "%.0f%%", frequency * 100))
                .font(.system(size: 10, design: .monospaced))
                .frame(width: 35, alignment: .trailing)
        }
    }
}

// MARK: - Strategy Bar

@available(macOS 13.0, *)
struct StrategyBar: View {
    let frequencies: [ActionType: Float]

    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: 0) {
                ForEach(ActionType.allCases) { action in
                    let freq = frequencies[action] ?? 0
                    if freq > 0.01 {
                        Rectangle()
                            .fill(action.color)
                            .frame(width: geometry.size.width * CGFloat(freq))
                    }
                }
            }
        }
        .frame(height: 20)
        .cornerRadius(3)
    }
}

// MARK: - Strategy Detail

@available(macOS 13.0, *)
struct StrategyDetailView: View {
    @ObservedObject var viewModel: PokerSolverViewModel
    @State private var selectedPosition: Position = .oop

    enum Position: String, CaseIterable, Identifiable {
        case oop = "OOP"
        case ip = "IP"
        var id: String { rawValue }
    }

    var currentStrategies: [HandStrategy] {
        selectedPosition == .oop ? viewModel.oopStrategies : viewModel.ipStrategies
    }

    var body: some View {
        if currentStrategies.isEmpty {
            VStack(spacing: 20) {
                Image(systemName: "list.bullet")
                    .font(.system(size: 60))
                    .foregroundColor(.gray.opacity(0.3))
                Text("Run the solver to see detailed strategies")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(spacing: 0) {
                // Position picker
                HStack {
                    Picker("Position", selection: $selectedPosition) {
                        ForEach(Position.allCases) { position in
                            Text(position.rawValue).tag(position)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 150)

                    Spacer()
                }
                .padding()
                .background(Color.gray.opacity(0.1))

                ActionFrequencyChart(strategies: currentStrategies)
            }
        }
    }
}

// MARK: - Game Tree Navigator

@available(macOS 13.0, *)
struct GameTreeNavigator: View {
    @ObservedObject var viewModel: PokerSolverViewModel

    var body: some View {
        GroupBox("Game Tree Navigator") {
            VStack(spacing: 16) {
                if !viewModel.gameNodes.isEmpty {
                    let currentNode = viewModel.gameNodes[viewModel.currentNodeIndex]

                    // Top section: Current node and navigation controls
                    HStack(spacing: 16) {
                        // Navigation buttons
                        HStack(spacing: 8) {
                            Button(action: { previousNode() }) {
                                Image(systemName: "chevron.left.circle.fill")
                                    .font(.title2)
                            }
                            .buttonStyle(.plain)
                            .disabled(viewModel.currentNodeIndex == 0)
                            .opacity(viewModel.currentNodeIndex == 0 ? 0.3 : 1.0)

                            Text("Node \(viewModel.currentNodeIndex + 1)/\(viewModel.gameNodes.count)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(width: 70)

                            Button(action: { nextNode() }) {
                                Image(systemName: "chevron.right.circle.fill")
                                    .font(.title2)
                            }
                            .buttonStyle(.plain)
                            .disabled(viewModel.currentNodeIndex == viewModel.gameNodes.count - 1)
                            .opacity(viewModel.currentNodeIndex == viewModel.gameNodes.count - 1 ? 0.3 : 1.0)
                        }

                        Divider()

                        // Current node info - larger and more prominent
                        VStack(alignment: .leading, spacing: 6) {
                            // Position badge
                            HStack {
                                Text(currentNode.position == .oop ? "OOP" : "IP")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 4)
                                    .background(currentNode.position == .oop ? Color.green : Color.blue)
                                    .cornerRadius(6)

                                Text("to act")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)

                                Spacer()

                                // Pot size
                                HStack(spacing: 4) {
                                    Image(systemName: "dollarsign.circle.fill")
                                        .foregroundColor(.orange)
                                    Text("\(Int(currentNode.potSize)) BB")
                                        .font(.headline)
                                        .fontWeight(.bold)
                                        .foregroundColor(.orange)
                                }
                            }

                            // Action sequence breadcrumb
                            if !currentNode.actionSequence.isEmpty {
                                HStack(spacing: 4) {
                                    Image(systemName: "arrow.turn.down.right")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    ForEach(Array(currentNode.actionSequence.enumerated()), id: \.offset) { index, action in
                                        if index > 0 {
                                            Image(systemName: "arrow.right")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        Text(action.name)
                                            .font(.caption)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(action.color.opacity(0.3))
                                            .cornerRadius(4)
                                    }
                                }
                            } else {
                                HStack(spacing: 4) {
                                    Image(systemName: "flag.fill")
                                        .font(.caption)
                                        .foregroundColor(.green)
                                    Text("Initial Decision Point")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    .padding(12)
                    .background(Color.blue.opacity(0.05))
                    .cornerRadius(8)

                    // Available actions - more prominent
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Available Actions:")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            Spacer()
                            Text("Click a node below to jump to it")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }

                        HStack(spacing: 10) {
                            ForEach(currentNode.availableActions, id: \.self) { action in
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(action.color)
                                        .frame(width: 10, height: 10)
                                    Text(action.name)
                                        .font(.callout)
                                        .fontWeight(.medium)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(action.color.opacity(0.15))
                                .cornerRadius(6)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(action.color, lineWidth: 1.5)
                                )
                            }
                            Spacer()
                        }
                    }

                    Divider()

                    // Visual tree timeline
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Game Tree Timeline")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)

                        HStack(spacing: 0) {
                            ForEach(Array(viewModel.gameNodes.enumerated()), id: \.offset) { index, node in
                                // Node button
                                Button(action: { viewModel.selectNode(index) }) {
                                    VStack(spacing: 4) {
                                        // Node circle
                                        ZStack {
                                            Circle()
                                                .fill(index == viewModel.currentNodeIndex ?
                                                      (node.position == .oop ? Color.green : Color.blue) :
                                                      Color.gray.opacity(0.3))
                                                .frame(width: 40, height: 40)

                                            if index == viewModel.currentNodeIndex {
                                                Circle()
                                                    .strokeBorder(Color.white, lineWidth: 3)
                                                    .frame(width: 40, height: 40)
                                            }

                                            Text("\(index + 1)")
                                                .font(.headline)
                                                .fontWeight(.bold)
                                                .foregroundColor(index == viewModel.currentNodeIndex ? .white : .secondary)
                                        }

                                        // Position label
                                        Text(node.position == .oop ? "OOP" : "IP")
                                            .font(.caption2)
                                            .fontWeight(index == viewModel.currentNodeIndex ? .bold : .regular)
                                            .foregroundColor(index == viewModel.currentNodeIndex ?
                                                            (node.position == .oop ? .green : .blue) : .secondary)

                                        // Action summary
                                        if !node.actionSequence.isEmpty {
                                            Text(node.actionSequence.last?.name ?? "")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        } else {
                                            Text("Start")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    .frame(width: 60)
                                }
                                .buttonStyle(.plain)

                                // Connecting line
                                if index < viewModel.gameNodes.count - 1 {
                                    Rectangle()
                                        .fill(index < viewModel.currentNodeIndex ? Color.blue : Color.gray.opacity(0.3))
                                        .frame(height: 2)
                                        .frame(maxWidth: .infinity)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.vertical, 12)
        }
        .padding(.horizontal)
        .padding(.top)
    }

    private func previousNode() {
        if viewModel.currentNodeIndex > 0 {
            viewModel.selectNode(viewModel.currentNodeIndex - 1)
        }
    }

    private func nextNode() {
        if viewModel.currentNodeIndex < viewModel.gameNodes.count - 1 {
            viewModel.selectNode(viewModel.currentNodeIndex + 1)
        }
    }
}

// MARK: - Performance View

@available(macOS 13.0, *)
struct PerformanceView: View {
    @ObservedObject var viewModel: PokerSolverViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                GroupBox("Solver Statistics") {
                    VStack(alignment: .leading, spacing: 12) {
                        StatRow(label: "Total Iterations", value: "\(viewModel.currentIteration)")
                        StatRow(label: "Info Sets", value: "\(viewModel.numInfoSets)")
                        StatRow(label: "Actions per Set", value: "\(viewModel.numActions)")
                        StatRow(label: "Avg Iteration Time", value: String(format: "%.2fms", viewModel.avgIterationTime))
                        StatRow(label: "Total Solve Time", value: String(format: "%.1fs", viewModel.totalSolveTime))
                    }
                }

                GroupBox("Convergence") {
                    VStack(alignment: .leading, spacing: 12) {
                        StatRow(label: "Current Exploitability", value: String(format: "%.4f%%", viewModel.currentExploitability))
                        StatRow(label: "Target Exploitability", value: String(format: "%.4f%%", viewModel.targetExploitability))
                        StatRow(label: "Status", value: viewModel.hasConverged ? "Converged ✓" : "In Progress")
                    }
                }
            }
            .padding()
        }
    }
}

// MARK: - Game Variant Selector

@available(macOS 13.0, *)
struct GameVariantSelector: View {
    @ObservedObject var viewModel: PokerSolverViewModel

    var body: some View {
        GroupBox("Game Variant") {
            VStack(alignment: .leading, spacing: 12) {
                Picker("Select Game:", selection: $viewModel.gameVariant) {
                    ForEach(GameVariant.allCases) { variant in
                        Text(variant.rawValue).tag(variant)
                    }
                }
                .pickerStyle(.segmented)

                // Variant info
                HStack {
                    Image(systemName: variantIcon)
                        .foregroundColor(variantColor)
                        .font(.title3)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("\(viewModel.gameVariant.config.holeCards) hole cards")
                                .font(.caption)

                            if viewModel.gameVariant.config.boardCards > 0 {
                                Text("•")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text("\(viewModel.gameVariant.config.boardCards) board cards")
                                    .font(.caption)
                            }

                            Text("•")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(viewModel.gameVariant.config.bettingStructure.description)
                                .font(.caption)
                        }

                        if case .exactly(let hole, let board) = viewModel.gameVariant.config.useCards {
                            Text("Must use exactly \(hole) from hole, \(board) from board")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }

                        if viewModel.gameVariant.config.deckType == .shortDeck {
                            Text("36-card deck (6-A) • Flush > Full House")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        }

                        if viewModel.gameVariant.config.gameType == .draw {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.caption2)
                                Text("\(viewModel.gameVariant.config.drawRounds) draw round\(viewModel.gameVariant.config.drawRounds == 1 ? "" : "s") • Lowball")
                                    .font(.caption2)
                            }
                            .foregroundColor(.purple)

                            Text("Best hand: \(viewModel.gameVariant.config.handRanking.nutHand)")
                                .font(.caption2)
                                .foregroundColor(.green)
                        }
                    }

                    Spacer()
                }
                .padding(.top, 4)
            }
            .padding(.vertical, 8)
        }
    }

    private var variantIcon: String {
        switch viewModel.gameVariant {
        case .nlhe: return "suit.heart.fill"
        case .plo, .plo5: return "square.grid.2x2.fill"
        case .shortDeck: return "chart.line.uptrend.xyaxis"
        case .deuce7Single, .deuce7Triple: return "arrow.triangle.2.circlepath.circle.fill"
        }
    }

    private var variantColor: Color {
        switch viewModel.gameVariant {
        case .nlhe, .plo, .plo5: return .blue
        case .shortDeck: return .orange
        case .deuce7Single, .deuce7Triple: return .purple
        }
    }
}

extension BettingStructure {
    var description: String {
        switch self {
        case .noLimit: return "No-Limit"
        case .potLimit: return "Pot-Limit"
        case .fixedLimit: return "Fixed-Limit"
        }
    }
}

// MARK: - Preview

@available(macOS 13.0, *)
struct PokerSolverView_Previews: PreviewProvider {
    static var previews: some View {
        PokerSolverView(viewModel: PokerSolverViewModel())
            .frame(width: 1200, height: 800)
    }
}
