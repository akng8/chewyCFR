import SwiftUI

// MARK: - Range Selector

@available(macOS 13.0, *)
struct RangeSelector: View {
    @Binding var range: Range
    let position: String
    @State private var selectedHandType: HandType?

    var body: some View {
        GroupBox("\(position) Range") {
            VStack(alignment: .leading, spacing: 15) {
                // Stats
                HStack {
                    Text("\(range.totalCombos) combos")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Text("\(String(format: "%.1f%%", range.percentage))")
                        .font(.subheadline)
                        .bold()
                    Spacer()
                }

                // Range grid (13x13)
                RangeGrid(range: $range, selectedHandType: $selectedHandType)
                    .frame(minHeight: 350, idealHeight: 400)

                // Preset buttons
                HStack(spacing: 8) {
                    Button("Clear") { range.clear() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                    Button("100%") { range.selectAll() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                    Spacer()

                    Menu("Presets") {
                        Button("Top 15%") { range.loadPreset(.top15) }
                        Button("Top 25%") { range.loadPreset(.top25) }
                        Button("Top 50%") { range.loadPreset(.top50) }
                        Divider()
                        Button("Calling Range") { range.loadPreset(.calling) }
                        Button("3-Bet Range") { range.loadPreset(.threeBet) }
                        Button("Broadway+") { range.loadPreset(.broadwayPlus) }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }

                // Selected hand details
                if let handType = selectedHandType {
                    HStack {
                        Text(handType.notation)
                            .font(.headline)
                        Spacer()
                        let weight = range.getWeight(for: handType)
                        Slider(
                            value: Binding(
                                get: { weight },
                                set: { range.setWeight($0, for: handType) }
                            ),
                            in: 0...1
                        )
                        .frame(width: 100)
                        Text("\(Int(weight * 100))%")
                            .font(.caption)
                            .frame(width: 40)
                    }
                    .padding(.top, 8)
                }
            }
            .padding(.vertical, 8)
        }
    }
}

@available(macOS 13.0, *)
struct RangeGrid: View {
    @Binding var range: Range
    @Binding var selectedHandType: HandType?

    var body: some View {
        Grid(horizontalSpacing: 2, verticalSpacing: 2) {
            ForEach(Array(Card.Rank.allCases.reversed().enumerated()), id: \.offset) { row, rank1 in
                GridRow {
                    ForEach(Array(Card.Rank.allCases.reversed().enumerated()), id: \.offset) { col, rank2 in
                        let handType = getHandType(rank1: rank1, rank2: rank2, row: row, col: col)
                        RangeCell(
                            handType: handType,
                            weight: range.getWeight(for: handType),
                            isSelected: selectedHandType == handType,
                            onTap: {
                                range.toggle(handType)
                            },
                            onLongPress: {
                                selectedHandType = handType
                            }
                        )
                    }
                }
            }
        }
    }

    private func getHandType(rank1: Card.Rank, rank2: Card.Rank, row: Int, col: Int) -> HandType {
        if row == col {
            // Diagonal = pairs
            return HandType(rank1: rank1, rank2: rank1, category: .pair)
        } else if row < col {
            // Above diagonal = suited
            return HandType(rank1: rank1, rank2: rank2, category: .suited)
        } else {
            // Below diagonal = offsuit
            return HandType(rank1: rank1, rank2: rank2, category: .offsuit)
        }
    }
}

@available(macOS 13.0, *)
struct RangeCell: View {
    let handType: HandType
    let weight: Float
    let isSelected: Bool
    let onTap: () -> Void
    let onLongPress: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(handType.notation)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(textColor)
                .frame(width: 28, height: 28)
                .background(backgroundColor)
                .cornerRadius(2)
                .overlay(
                    RoundedRectangle(cornerRadius: 2)
                        .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
                )
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.5)
                .onEnded { _ in
                    onLongPress()
                }
        )
    }

    private var backgroundColor: Color {
        if weight == 0 {
            return Color.gray.opacity(0.1)
        } else if handType.category == .pair {
            return Color.green.opacity(Double(weight) * 0.7)
        } else if handType.category == .suited {
            return Color.blue.opacity(Double(weight) * 0.7)
        } else {
            return Color.red.opacity(Double(weight) * 0.7)
        }
    }

    private var textColor: Color {
        weight > 0.5 ? .white : .primary
    }
}

// MARK: - Preview

@available(macOS 13.0, *)
struct RangeSelector_Previews: PreviewProvider {
    static var previews: some View {
        RangeSelector(
            range: .constant(Range.Preset.top25.build()),
            position: "OOP"
        )
        .frame(width: 600)
        .padding()
    }
}
