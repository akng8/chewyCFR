import SwiftUI

// MARK: - Strategy Heatmap View

@available(macOS 13.0, *)
struct StrategyHeatmapView: View {
    let strategies: [HandStrategy]
    @State private var selectedAction: ActionType = .check
    @State private var selectedHand: HandType?

    var body: some View {
        VStack(spacing: 20) {
            // Action selector
            Picker("Action", selection: $selectedAction) {
                ForEach(ActionType.allCases) { action in
                    Text(action.name).tag(action)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            // Heatmap grid
            GroupBox("Strategy Heatmap - \(selectedAction.name)") {
                VStack(spacing: 0) {
                    StrategyGrid(
                        strategies: strategies,
                        action: selectedAction,
                        selectedHand: $selectedHand
                    )

                    // Legend
                    HStack {
                        Text("0%")
                            .font(.caption2)
                        Spacer()
                        HStack(spacing: 0) {
                            ForEach(0..<20) { i in
                                Rectangle()
                                    .fill(heatmapColor(Float(i) / 20.0))
                                    .frame(width: 15, height: 20)
                            }
                        }
                        Spacer()
                        Text("100%")
                            .font(.caption2)
                    }
                    .padding(.top, 8)
                }
            }

            // Selected hand details
            if let hand = selectedHand,
               let strategy = strategies.first(where: { $0.handType == hand }) {
                HandStrategyDetail(strategy: strategy)
            }

            Spacer()
        }
        .padding()
    }

    private func heatmapColor(_ frequency: Float) -> Color {
        // Gradient from blue (0%) -> green (50%) -> red (100%)
        if frequency < 0.5 {
            let t = frequency * 2
            return Color(
                red: 0,
                green: Double(t),
                blue: Double(1.0 - t)
            )
        } else {
            let t = (frequency - 0.5) * 2
            return Color(
                red: Double(t),
                green: Double(1.0 - t),
                blue: 0
            )
        }
    }
}

@available(macOS 13.0, *)
struct StrategyGrid: View {
    let strategies: [HandStrategy]
    let action: ActionType
    @Binding var selectedHand: HandType?

    private let gridLayout = Array(repeating: GridItem(.flexible(), spacing: 1), count: 13)

    var body: some View {
        LazyVGrid(columns: gridLayout, spacing: 1) {
            ForEach(Array(Card.Rank.allCases.reversed().enumerated()), id: \.offset) { row, rank1 in
                ForEach(Array(Card.Rank.allCases.reversed().enumerated()), id: \.offset) { col, rank2 in
                    let handType = getHandType(rank1: rank1, rank2: rank2, row: row, col: col)
                    let frequency = getFrequency(for: handType, action: action)

                    Button(action: { selectedHand = handType }) {
                        VStack(spacing: 2) {
                            Text(handType.notation)
                                .font(.system(size: 9, weight: .medium, design: .monospaced))
                            Text(String(format: "%.0f%%", frequency * 100))
                                .font(.system(size: 7))
                        }
                        .foregroundColor(textColor(for: frequency))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .aspectRatio(1.0, contentMode: .fit)
                        .background(heatmapColor(frequency))
                        .overlay(
                            RoundedRectangle(cornerRadius: 2)
                                .stroke(
                                    selectedHand == handType ? Color.white : Color.clear,
                                    lineWidth: 2
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .aspectRatio(1.0, contentMode: .fit)
    }

    private func getHandType(rank1: Card.Rank, rank2: Card.Rank, row: Int, col: Int) -> HandType {
        if row == col {
            return HandType(rank1: rank1, rank2: rank1, category: .pair)
        } else if row < col {
            return HandType(rank1: rank1, rank2: rank2, category: .suited)
        } else {
            return HandType(rank1: rank1, rank2: rank2, category: .offsuit)
        }
    }

    private func getFrequency(for handType: HandType, action: ActionType) -> Float {
        guard let strategy = strategies.first(where: { $0.handType == handType }) else {
            return 0.0
        }
        return strategy.frequencies[action] ?? 0.0
    }

    private func heatmapColor(_ frequency: Float) -> Color {
        if frequency < 0.5 {
            let t = frequency * 2
            return Color(red: 0, green: Double(t), blue: Double(1.0 - t))
        } else {
            let t = (frequency - 0.5) * 2
            return Color(red: Double(t), green: Double(1.0 - t), blue: 0)
        }
    }

    private func textColor(for frequency: Float) -> Color {
        frequency > 0.4 ? .white : .primary
    }
}

// MARK: - Hand Strategy Detail

@available(macOS 13.0, *)
struct HandStrategyDetail: View {
    let strategy: HandStrategy

    var body: some View {
        GroupBox("Strategy for \(strategy.handType.notation)") {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(ActionType.allCases) { action in
                    let freq = strategy.frequencies[action] ?? 0.0
                    let ev = strategy.evs[action] ?? 0.0

                    HStack {
                        Circle()
                            .fill(action.color)
                            .frame(width: 12, height: 12)

                        Text(action.name)
                            .frame(width: 60, alignment: .leading)

                        ProgressView(value: Double(freq))
                            .frame(width: 150)

                        Text("\(Int(freq * 100))%")
                            .font(.system(.body, design: .monospaced))
                            .frame(width: 40, alignment: .trailing)

                        Spacer()

                        Text(String(format: "%.3f BB", ev))
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(ev > 0 ? .green : (ev < 0 ? .red : .secondary))
                            .frame(width: 80, alignment: .trailing)
                    }
                }

                Divider()

                HStack {
                    Text("Expected Value:")
                        .bold()
                    Spacer()
                    Text(String(format: "%.3f BB", strategy.totalEV))
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(strategy.totalEV > 0 ? .green : .red)
                }
            }
            .padding(.vertical, 8)
        }
    }
}

// MARK: - Action Frequency Chart

@available(macOS 13.0, *)
struct ActionFrequencyChart: View {
    let strategies: [HandStrategy]

    var body: some View {
        VStack(spacing: 20) {
            GroupBox("Overall Action Distribution") {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(ActionType.allCases) { action in
                        let freq = overallFrequency(for: action)
                        HStack {
                            Circle()
                                .fill(action.color)
                                .frame(width: 12, height: 12)
                            Text(action.name)
                                .frame(width: 70, alignment: .leading)
                            ProgressView(value: freq)
                                .frame(width: 200)
                            Text("\(Int(freq * 100))%")
                                .font(.system(.caption, design: .monospaced))
                                .frame(width: 50, alignment: .trailing)
                        }
                    }
                }
                .padding()
            }

            GroupBox("Top 20 Hands") {
                List(strategies.prefix(20)) { strategy in
                    HStack {
                        Text(strategy.handType.notation)
                            .font(.system(.body, design: .monospaced))
                            .frame(width: 50)

                        // Mini frequency bar
                        GeometryReader { geometry in
                            HStack(spacing: 0) {
                                ForEach(ActionType.allCases) { action in
                                    let freq = strategy.frequencies[action] ?? 0.0
                                    Rectangle()
                                        .fill(action.color)
                                        .frame(width: geometry.size.width * CGFloat(freq))
                                }
                            }
                        }
                        .frame(height: 20)

                        Text(String(format: "%.2f", strategy.totalEV))
                            .font(.system(.caption, design: .monospaced))
                            .foregroundColor(strategy.totalEV > 0 ? .green : .red)
                            .frame(width: 50, alignment: .trailing)
                    }
                }
            }
        }
        .padding()
    }

    private func overallFrequency(for action: ActionType) -> Double {
        guard !strategies.isEmpty else { return 0 }

        let total = strategies.reduce(0.0) { sum, strategy in
            sum + Double(strategy.frequencies[action] ?? 0.0)
        }

        return total / Double(strategies.count)
    }
}

// MARK: - Hand Strategy Model

// MARK: - UI Game Node

struct UIGameNode: Identifiable {
    let id = UUID()
    let position: PlayerPosition
    let actionSequence: [ActionType]
    let availableActions: [ActionType]
    let potSize: Float

    enum PlayerPosition {
        case oop
        case ip
    }

    var description: String {
        if actionSequence.isEmpty {
            return "\(position == .oop ? "OOP" : "IP") to act (Pot: \(Int(potSize)) BB)"
        } else {
            let actions = actionSequence.map { $0.name }.joined(separator: " → ")
            return "\(actions) | \(position == .oop ? "OOP" : "IP") to act (Pot: \(Int(potSize)) BB)"
        }
    }
}

struct HandStrategy: Identifiable {
    let id = UUID()
    let handType: HandType
    let frequencies: [ActionType: Float]
    let evs: [ActionType: Float]

    var totalEV: Float {
        var ev: Float = 0
        for (action, freq) in frequencies {
            ev += freq * (evs[action] ?? 0)
        }
        return ev
    }

    // Generate mock data for preview with valid actions
    static func mock(for handType: HandType, validActions: [ActionType] = ActionType.allCases) -> HandStrategy {
        var frequencies: [ActionType: Float] = [:]
        var evs: [ActionType: Float] = [:]

        // Only use valid actions
        var total: Float = 0
        for action in validActions {
            let freq = Float.random(in: 0...1)
            frequencies[action] = freq
            total += freq
        }

        // Normalize valid actions
        for action in validActions {
            frequencies[action] = (frequencies[action] ?? 0) / total
            evs[action] = Float.random(in: -0.5...0.5)
        }

        // Set invalid actions to 0
        for action in ActionType.allCases where !validActions.contains(action) {
            frequencies[action] = 0
            evs[action] = 0
        }

        return HandStrategy(handType: handType, frequencies: frequencies, evs: evs)
    }
}

// MARK: - Preview

@available(macOS 13.0, *)
struct StrategyHeatmapView_Previews: PreviewProvider {
    static var previews: some View {
        StrategyHeatmapView(
            strategies: HandType.allHandTypes.prefix(50).map { HandStrategy.mock(for: $0) }
        )
        .frame(width: 900, height: 700)
    }
}
