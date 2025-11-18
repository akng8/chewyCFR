import SwiftUI

// MARK: - 2-7 Range Selector

@available(macOS 13.0, *)
struct Deuce7RangeSelector: View {
    @Binding var range: Deuce7Range
    let position: String

    @State private var selectedPreset: String = "Standard (Good Pats)"

    var body: some View {
        GroupBox(position) {
            VStack(alignment: .leading, spacing: 16) {
                // Preset selector
                HStack {
                    Text("Preset:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    Picker("", selection: $selectedPreset) {
                        ForEach(Deuce7Range.presetNames, id: \.self) { name in
                            Text(name).tag(name)
                        }
                    }
                    .labelsHidden()
                    .onChange(of: selectedPreset) { newPreset in
                        range = Deuce7Range.preset(named: newPreset)
                    }

                    Spacer()

                    // Stats
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(range.totalCombos) combos")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(String(format: "%.2f%%", range.rangePercentage))
                            .font(.caption2)
                            .foregroundColor(.blue)
                    }
                }

                Divider()

                // Category sliders
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(Deuce7Range.HandCategory.allCases) { category in
                            CategoryRow(
                                category: category,
                                weight: range.getWeight(for: category),
                                onWeightChange: { newWeight in
                                    range.setWeight(newWeight, for: category)
                                }
                            )
                        }
                    }
                }
                .frame(maxHeight: 400)
            }
            .padding()
        }
    }
}

// MARK: - Category Row

@available(macOS 13.0, *)
struct CategoryRow: View {
    let category: Deuce7Range.HandCategory
    let weight: Float
    let onWeightChange: (Float) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                // Category name with icon
                HStack(spacing: 6) {
                    Image(systemName: iconForCategory)
                        .font(.caption)
                        .foregroundColor(colorForCategory)
                        .frame(width: 20)

                    Text(category.rawValue)
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Spacer()

                    // Weight percentage
                    Text("\(Int(weight * 100))%")
                        .font(.system(.caption, design: .monospaced))
                        .foregroundColor(.secondary)
                        .frame(width: 45, alignment: .trailing)
                }

                // Slider
                Slider(value: Binding(
                    get: { Double(weight) },
                    set: { onWeightChange(Float($0)) }
                ), in: 0...1)
                .frame(width: 150)
            }

            // Description
            Text(category.description)
                .font(.caption2)
                .foregroundColor(.secondary)
                .padding(.leading, 26)
        }
        .opacity(weight > 0 ? 1.0 : 0.6)
    }

    private var iconForCategory: String {
        switch category {
        case .sevenLow:
            return "star.fill"
        case .eightLow:
            return "star"
        case .nineLow, .tenLow:
            return "checkmark.circle"
        case .jackLow, .queenLow:
            return "circle"
        case .kingLow, .aceLow:
            return "xmark.circle"
        case .onePair:
            return "2.circle"
        case .twoPair:
            return "square.grid.2x2"
        case .trips:
            return "square.grid.3x3"
        case .straight:
            return "arrow.right"
        case .flush:
            return "suit.spade.fill"
        case .fullHouse, .quads, .straightFlush:
            return "exclamationmark.triangle.fill"
        }
    }

    private var colorForCategory: Color {
        switch category {
        case .sevenLow:
            return .green
        case .eightLow:
            return .blue
        case .nineLow, .tenLow:
            return .cyan
        case .jackLow, .queenLow:
            return .orange
        case .kingLow, .aceLow:
            return .red
        default:
            return .gray
        }
    }
}

// MARK: - Range Summary View

@available(macOS 13.0, *)
struct Deuce7RangeSummary: View {
    let range: Deuce7Range

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Range Summary")
                .font(.headline)

            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total Combos")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(range.totalCombos)")
                        .font(.title3)
                        .fontWeight(.bold)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Range %")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(String(format: "%.2f%%", range.rangePercentage))
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                }

                Spacer()
            }

            // Category breakdown
            VStack(alignment: .leading, spacing: 4) {
                Text("Included Categories:")
                    .font(.caption)
                    .foregroundColor(.secondary)

                ForEach(Deuce7Range.HandCategory.allCases.filter { range.getWeight(for: $0) > 0 }) { category in
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 6, height: 6)
                        Text(category.rawValue)
                            .font(.caption2)
                        Text("(\(Int(range.getWeight(for: category) * 100))%)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

// MARK: - Preview

@available(macOS 13.0, *)
struct Deuce7RangeSelector_Previews: PreviewProvider {
    static var previews: some View {
        Deuce7RangeSelector(range: .constant(.standard), position: "OOP Range")
            .frame(width: 500, height: 600)
            .padding()
    }
}
