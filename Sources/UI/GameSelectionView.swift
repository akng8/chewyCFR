import SwiftUI

// MARK: - Game Selection View

@available(macOS 13.0, *)
struct GameSelectionView: View {
    @Binding var selectedVariant: GameVariant?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Header - more compact
            VStack(spacing: 8) {
                Image(systemName: "suit.spade.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.blue, .purple],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Text("Poker Solver")
                    .font(.system(size: 28, weight: .bold))

                Text("Select a game variant to begin")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.top, 30)
            .padding(.bottom, 24)

            // Game variant cards
            ScrollView {
                LazyVGrid(columns: [
                    GridItem(.adaptive(minimum: 280, maximum: 350), spacing: 16)
                ], spacing: 16) {
                    ForEach(GameVariant.allCases) { variant in
                        GameVariantCard(variant: variant) {
                            selectedVariant = variant
                        }
                    }
                }
                .padding(.horizontal, 30)
                .padding(.bottom, 30)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(NSColor.windowBackgroundColor))
    }
}

// MARK: - Game Variant Card

@available(macOS 13.0, *)
struct GameVariantCard: View {
    let variant: GameVariant
    let onSelect: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 12) {
                // Header with icon
                HStack {
                    Image(systemName: variantIcon)
                        .font(.system(size: 24))
                        .foregroundColor(variantColor)
                        .frame(width: 40, height: 40)
                        .background(variantColor.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 10))

                    Spacer()

                    Image(systemName: "arrow.right.circle.fill")
                        .font(.title3)
                        .foregroundColor(variantColor)
                        .opacity(isHovered ? 1.0 : 0.3)
                }

                // Title
                Text(variant.rawValue)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Divider()

                // Details - more compact
                VStack(alignment: .leading, spacing: 6) {
                    DetailRow(
                        icon: "square.stack.3d.up.fill",
                        text: "\(variant.config.holeCards) hole cards"
                    )

                    if variant.config.boardCards > 0 {
                        DetailRow(
                            icon: "square.grid.3x3.fill",
                            text: "\(variant.config.boardCards) board cards"
                        )
                    }

                    DetailRow(
                        icon: "dollarsign.circle.fill",
                        text: variant.config.bettingStructure.description
                    )

                    if variant.config.gameType == .draw {
                        DetailRow(
                            icon: "arrow.triangle.2.circlepath",
                            text: "\(variant.config.drawRounds) draw round\(variant.config.drawRounds == 1 ? "" : "s")",
                            color: .purple
                        )
                    }
                }

                // Special rules
                if case .exactly(let hole, let board) = variant.config.useCards {
                    VStack(alignment: .leading, spacing: 4) {
                        Divider()
                        HStack {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(.blue)
                                .font(.caption)
                            Text("Must use exactly \(hole) from hole, \(board) from board")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                } else if variant.config.handRanking == .shortDeck {
                    VStack(alignment: .leading, spacing: 4) {
                        Divider()
                        HStack {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(.orange)
                                .font(.caption)
                            Text("Flush beats Full House")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                } else if variant.config.handRanking.isLowball {
                    VStack(alignment: .leading, spacing: 4) {
                        Divider()
                        HStack {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(.purple)
                                .font(.caption)
                            Text("Lowball: Best hand is \(variant.config.handRanking.nutHand)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(NSColor.controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        isHovered ? variantColor : Color.clear,
                        lineWidth: 2
                    )
            )
            .shadow(
                color: isHovered ? variantColor.opacity(0.2) : Color.black.opacity(0.08),
                radius: isHovered ? 8 : 3,
                x: 0,
                y: isHovered ? 4 : 1
            )
            .scaleEffect(isHovered ? 1.015 : 1.0)
            .animation(.easeInOut(duration: 0.2), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }

    private var variantIcon: String {
        switch variant {
        case .nlhe:
            return "suit.heart.fill"
        case .plo, .plo5:
            return "square.grid.2x2.fill"
        case .shortDeck:
            return "chart.line.uptrend.xyaxis"
        case .deuce7Single, .deuce7Triple:
            return "arrow.triangle.2.circlepath.circle.fill"
        }
    }

    private var variantColor: Color {
        switch variant {
        case .nlhe:
            return .blue
        case .plo, .plo5:
            return .green
        case .shortDeck:
            return .orange
        case .deuce7Single, .deuce7Triple:
            return .purple
        }
    }
}

// MARK: - Detail Row

@available(macOS 13.0, *)
struct DetailRow: View {
    let icon: String
    let text: String
    var color: Color = .secondary

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(color)
                .frame(width: 16)

            Text(text)
                .font(.subheadline)
                .foregroundColor(.primary)
        }
    }
}

// MARK: - Preview

@available(macOS 13.0, *)
struct GameSelectionView_Previews: PreviewProvider {
    static var previews: some View {
        GameSelectionView(selectedVariant: .constant(nil))
            .frame(width: 1000, height: 800)
    }
}
