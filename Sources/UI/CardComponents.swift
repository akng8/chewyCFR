import SwiftUI

// MARK: - Card Selector Component

@available(macOS 13.0, *)
struct CardSelector: View {
    @Binding var selectedCards: [Card]
    let maxCards: Int
    let excludedCards: Set<Card>
    let onSelect: ((Card) -> Void)?

    init(selectedCards: Binding<[Card]>,
         maxCards: Int = 52,
         excludedCards: Set<Card> = [],
         onSelect: ((Card) -> Void)? = nil) {
        self._selectedCards = selectedCards
        self.maxCards = maxCards
        self.excludedCards = excludedCards
        self.onSelect = onSelect
    }

    var body: some View {
        VStack(spacing: 20) {
            // Ranks as columns, suits as rows
            VStack(spacing: 4) {
                ForEach(Card.Suit.allCases.reversed(), id: \.self) { suit in
                    HStack(spacing: 4) {
                        ForEach(Card.Rank.allCases.reversed(), id: \.self) { rank in
                            let card = Card(rank: rank, suit: suit)
                            CardButton(
                                card: card,
                                isSelected: selectedCards.contains(card),
                                isDisabled: excludedCards.contains(card) ||
                                           (selectedCards.count >= maxCards && !selectedCards.contains(card)),
                                action: {
                                    toggleCard(card)
                                    onSelect?(card)
                                }
                            )
                        }
                    }
                }
            }

            // Selected cards display
            if !selectedCards.isEmpty {
                HStack {
                    Text("Selected:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    ForEach(selectedCards) { card in
                        Text(card.notation)
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.2))
                            .cornerRadius(4)
                    }
                }
            }
        }
    }

    private func toggleCard(_ card: Card) {
        if let index = selectedCards.firstIndex(of: card) {
            selectedCards.remove(at: index)
        } else if selectedCards.count < maxCards {
            selectedCards.append(card)
        }
    }
}

@available(macOS 13.0, *)
struct CardButton: View {
    let card: Card
    let isSelected: Bool
    let isDisabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(card.rank.symbol)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.primary)
                Text(card.suit.symbol)
                    .font(.system(size: 14))
                    .foregroundColor(card.suit.color)
            }
            .frame(width: 32, height: 48)
            .background(backgroundColor)
            .cornerRadius(4)
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.3 : 1.0)
    }

    private var backgroundColor: Color {
        if isSelected {
            return Color.blue.opacity(0.3)
        } else if isDisabled {
            return Color.gray.opacity(0.1)
        } else {
            // Light gray background for better contrast
            return Color(white: 0.95)
        }
    }
}

// MARK: - Card Slot Component

@available(macOS 13.0, *)
struct CardSlot: View {
    let card: Card?
    let label: String?
    let onTap: () -> Void

    init(card: Card?, label: String? = nil, onTap: @escaping () -> Void) {
        self.card = card
        self.label = label
        self.onTap = onTap
    }

    var body: some View {
        VStack(spacing: 4) {
            if let label = label {
                Text(label)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Button(action: onTap) {
                if let card = card {
                    VStack(spacing: 4) {
                        Text(card.rank.symbol)
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        Text(card.suit.symbol)
                            .font(.title2)
                            .foregroundColor(card.suit.color)
                    }
                    .frame(width: 70, height: 100)
                    .background(Color(white: 0.95))
                    .cornerRadius(8)
                    .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
                } else {
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(
                            style: StrokeStyle(lineWidth: 2, dash: [5, 3])
                        )
                        .foregroundColor(.gray.opacity(0.5))
                        .frame(width: 70, height: 100)
                        .overlay(
                            Image(systemName: "plus")
                                .foregroundColor(.gray.opacity(0.5))
                        )
                }
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Board Input View

@available(macOS 13.0, *)
struct BoardInputView: View {
    @ObservedObject var viewModel: PokerSolverViewModel
    @State private var editingPosition: Int? = nil

    var body: some View {
        GroupBox("Board Cards") {
            VStack(alignment: .leading, spacing: 15) {
                HStack(spacing: 15) {
                    // Flop
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Flop")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        HStack(spacing: 6) {
                            ForEach(0..<3) { position in
                                CardSlot(
                                    card: viewModel.board.count > position ? viewModel.board[position] : nil,
                                    onTap: { editingPosition = position }
                                )
                            }
                        }
                    }

                    Divider()

                    // Turn
                    CardSlot(
                        card: viewModel.board.count > 3 ? viewModel.board[3] : nil,
                        label: "Turn",
                        onTap: { editingPosition = 3 }
                    )

                    // River
                    CardSlot(
                        card: viewModel.board.count > 4 ? viewModel.board[4] : nil,
                        label: "River",
                        onTap: { editingPosition = 4 }
                    )
                }

                // Clear button
                if !viewModel.board.isEmpty {
                    Button(action: { viewModel.board.removeAll() }) {
                        Label("Clear Board", systemImage: "xmark.circle")
                            .font(.caption)
                    }
                    .buttonStyle(.borderless)
                }
            }
            .padding(.vertical, 8)
        }
        .sheet(item: $editingPosition) { position in
            CardSelectionSheet(
                selectedCard: binding(for: position),
                excludedCards: Set(viewModel.board.enumerated().compactMap { index, card in
                    index == position ? nil : card
                }),
                onDismiss: { editingPosition = nil }
            )
        }
    }

    private func binding(for position: Int) -> Binding<Card?> {
        Binding(
            get: {
                guard position < viewModel.board.count else { return nil }
                return viewModel.board[position]
            },
            set: { newCard in
                if let card = newCard {
                    // Ensure board has enough slots
                    while viewModel.board.count <= position {
                        viewModel.board.append(Card(rank: .ace, suit: .spades))
                    }
                    viewModel.board[position] = card
                } else {
                    // Remove card at position
                    if position < viewModel.board.count {
                        viewModel.board.remove(at: position)
                        // If removing from middle, also remove everything after
                        if position < viewModel.board.count {
                            viewModel.board.removeSubrange(position...)
                        }
                    }
                }
            }
        )
    }
}

@available(macOS 13.0, *)
struct CardSelectionSheet: View {
    @Binding var selectedCard: Card?
    let excludedCards: Set<Card>
    let onDismiss: () -> Void

    @State private var tempSelection: [Card] = []

    var body: some View {
        VStack {
            HStack {
                Text("Select Card")
                    .font(.headline)
                Spacer()
                Button("Cancel") {
                    onDismiss()
                }
            }
            .padding()

            CardSelector(
                selectedCards: $tempSelection,
                maxCards: 1,
                excludedCards: excludedCards,
                onSelect: { card in
                    selectedCard = card
                    onDismiss()
                }
            )
            .padding()

            if let card = tempSelection.first {
                Button("Select \(card.notation)") {
                    selectedCard = card
                    onDismiss()
                }
                .buttonStyle(.borderedProminent)
                .padding()
            }
        }
        .frame(width: 600, height: 400)
        .onAppear {
            if let card = selectedCard {
                tempSelection = [card]
            }
        }
    }
}

// Helper extension for safe array access
extension Array {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

// Make Int identifiable for sheet
extension Int: Identifiable {
    public var id: Int { self }
}
