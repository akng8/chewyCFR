import Foundation

// MARK: - 2-7 Single Draw Pre-Draw Hand Classification

/// Pre-draw hand classes for 2-7 Single Draw poker
/// Classifies hands based on optimal draw strategy and hand strength
/// Expanded 27-bucket system with fine-grained classification
enum Deuce7PreDrawClassId: String, CaseIterable, Identifiable {
    // PAT HANDS (12 buckets) - hands that stand pat (draw 0)
    case pat7Premium = "PAT_7_PREMIUM"      // 7-5-4-3-2, 7-6-4-3-2 (nuts)
    case pat7Smooth = "PAT_7_SMOOTH"        // 7-6-5-3-2, 7-6-5-4-2 (other smooth 7s)
    case pat8Smooth = "PAT_8_SMOOTH"        // 8-6-4-3-2, 8-6-5-4-2 (premium 8s)
    case pat8Rough = "PAT_8_ROUGH"          // 8-7-6-5-3, 8-7-6-4-2 (rough 8s)
    case pat9Smooth = "PAT_9_SMOOTH"        // 9-7-5-4-2, 9-6-5-4-3 (premium 9s)
    case pat9Rough = "PAT_9_ROUGH"          // 9-8-7-6-4, 9-8-7-5-3 (rough 9s)
    case pat10Smooth = "PAT_10_SMOOTH"      // 10-7-5-4-2, 10-6-5-4-3 (premium 10s)
    case pat10Rough = "PAT_10_ROUGH"        // 10-9-8-7-5, 10-9-8-6-4 (rough 10s)
    case patJSnow = "PAT_J_SNOW"            // J-7-5-4-2 through J-10-9-8-6 (J-high pats for snow bluffs)
    case patQSnow = "PAT_Q_SNOW"            // Q-high pats (snow bluffs)
    case patKSnow = "PAT_K_SNOW"            // K-high pats (snow bluffs)
    case patTrash = "PAT_TRASH"             // A-high and worse (pairs, trips, etc.)

    // 1-CARD DRAWS (6 buckets)
    case draw1To7Smooth = "DRAW_1_TO_7_SMOOTH"    // 7-5-4-3-X, 6-5-4-3-X, 7-6-4-3-X (premium draws)
    case draw1To7Rough = "DRAW_1_TO_7_ROUGH"      // 7-6-5-4-X (only makes rough 7s)
    case draw1To8Smooth = "DRAW_1_TO_8_SMOOTH"    // 8-6-4-3-X, 8-5-4-3-X, 8-6-5-4-X (premium 8 draws)
    case draw1To8Rough = "DRAW_1_TO_8_ROUGH"      // 8-7-6-5-X, 8-7-6-4-X (rough 8 draws)
    case draw1To9Smooth = "DRAW_1_TO_9_SMOOTH"    // 9-6-5-4-X, 9-7-5-4-X (premium 9 draws)
    case draw1To9Rough = "DRAW_1_TO_9_ROUGH"      // 9-8-7-6-X, 9-8-7-5-X (rough 9 draws)

    // 2-CARD DRAWS (3 buckets)
    case draw2To7or8 = "DRAW_2_TO_7_OR_8"   // Strong cores drawing to 7 or 8: 7-5-3, 8-4-2, 6-5-2
    case draw2To9 = "DRAW_2_TO_9"           // Medium cores drawing to 9: 9-5-2, 7-6-4, 8-6-3
    case draw2Weak = "DRAW_2_WEAK"          // Weak cores: 10-8-3, J-9-4, any pair + low card

    // 3+ CARD DRAWS (6 buckets)
    case draw3Keep2Low = "DRAW_3_KEEP_2_LOW"    // Keep 2 low cards: 7-2, 5-3, 6-4, 8-2
    case draw3Keep2Mid = "DRAW_3_KEEP_2_MID"    // Keep 2 medium cards: 9-7, J-5, 10-6
    case draw4 = "DRAW_4"                       // Keep 1 low card: 2, 3, 4, 5
    case pairLow = "PAIR_LOW"                   // Low pairs: 2-2 through 6-6
    case pairHigh = "PAIR_HIGH"                 // High pairs: 7-7 through K-K (potential snow)
    case trash = "TRASH"                        // Straights, flushes, trips, quads, full houses

    var id: String { rawValue }
}

/// Pre-draw hand class with metadata
struct Deuce7PreDrawClass {
    let id: Deuce7PreDrawClassId
    let description: String
    let plannedDrawCount: Int  // 0..5
    let notes: String?

    /// All pre-draw class definitions
    static let allClasses: [Deuce7PreDrawClassId: Deuce7PreDrawClass] = [
        // PAT HANDS
        .pat7Premium: Deuce7PreDrawClass(
            id: .pat7Premium,
            description: "Premium 7-low pat hands (the nuts or near-nuts).",
            plannedDrawCount: 0,
            notes: "7-5-4-3-2 (absolute nuts), 7-6-4-3-2. Always stand pat."
        ),

        .pat7Smooth: Deuce7PreDrawClass(
            id: .pat7Smooth,
            description: "Smooth 7-low pat hands (strong but not premium).",
            plannedDrawCount: 0,
            notes: "7-6-5-3-2, 7-6-5-4-2. Very strong, stand pat in almost all spots."
        ),

        .pat8Smooth: Deuce7PreDrawClass(
            id: .pat8Smooth,
            description: "Smooth 8-low pat hands (premium 8s with good kickers).",
            plannedDrawCount: 0,
            notes: "8-6-4-3-2, 8-6-5-4-2, 8-6-5-3-2. Strong pat hands, stand pat most spots."
        ),

        .pat8Rough: Deuce7PreDrawClass(
            id: .pat8Rough,
            description: "Rough 8-low pat hands (8s with higher kickers).",
            plannedDrawCount: 0,
            notes: "8-7-6-5-3, 8-7-6-4-2. Decent pat hands, but vulnerable to better 8s and 7s."
        ),

        .pat9Smooth: Deuce7PreDrawClass(
            id: .pat9Smooth,
            description: "Smooth 9-low pat hands (premium 9s with good kickers).",
            plannedDrawCount: 0,
            notes: "9-7-5-4-2, 9-6-5-4-3. Marginal pat hands, may draw 1 in some spots."
        ),

        .pat9Rough: Deuce7PreDrawClass(
            id: .pat9Rough,
            description: "Rough 9-low pat hands (9s with higher kickers).",
            plannedDrawCount: 0,
            notes: "9-8-7-6-4, 9-8-7-5-3. Often better to draw 1 than stand pat."
        ),

        .pat10Smooth: Deuce7PreDrawClass(
            id: .pat10Smooth,
            description: "Smooth 10-low pat hands (premium 10s with good kickers).",
            plannedDrawCount: 0,
            notes: "10-7-5-4-2, 10-6-5-4-3. Weak pat hands, usually better to draw."
        ),

        .pat10Rough: Deuce7PreDrawClass(
            id: .pat10Rough,
            description: "Rough 10-low pat hands (10s with higher kickers).",
            plannedDrawCount: 0,
            notes: "10-9-8-7-5, 10-9-8-6-4. Very weak, almost never stand pat."
        ),

        .patJSnow: Deuce7PreDrawClass(
            id: .patJSnow,
            description: "J-high pat hands used for snow bluffs.",
            plannedDrawCount: 0,
            notes: "J-7-5-4-2 through J-10-9-8-6. Stand pat to represent strong hand."
        ),

        .patQSnow: Deuce7PreDrawClass(
            id: .patQSnow,
            description: "Q-high pat hands used for snow bluffs.",
            plannedDrawCount: 0,
            notes: "Q-high pats. Stand pat with blockers to represent strength."
        ),

        .patKSnow: Deuce7PreDrawClass(
            id: .patKSnow,
            description: "K-high pat hands used for snow bluffs.",
            plannedDrawCount: 0,
            notes: "K-high pats. Rare snow bluff, needs good blockers."
        ),

        .patTrash: Deuce7PreDrawClass(
            id: .patTrash,
            description: "Trash pat hands (A-high, pairs, trips, straights, flushes).",
            plannedDrawCount: 0,
            notes: "A-high pats, pairs, trips, etc. Usually fold or draw."
        ),

        // 1-CARD DRAWS
        .draw1To7Smooth: Deuce7PreDrawClass(
            id: .draw1To7Smooth,
            description: "Premium 1-card draws to smooth 7-low.",
            plannedDrawCount: 1,
            notes: "7-5-4-3-X, 6-5-4-3-X, 7-6-4-3-X. Best drawing hands."
        ),

        .draw1To7Rough: Deuce7PreDrawClass(
            id: .draw1To7Rough,
            description: "1-card draws to rough 7-low.",
            plannedDrawCount: 1,
            notes: "7-6-5-4-X. Good draw but only makes rough 7s."
        ),

        .draw1To8Smooth: Deuce7PreDrawClass(
            id: .draw1To8Smooth,
            description: "Premium 1-card draws to smooth 8-low.",
            plannedDrawCount: 1,
            notes: "8-6-4-3-X, 8-5-4-3-X, 8-6-5-4-X. Strong draws."
        ),

        .draw1To8Rough: Deuce7PreDrawClass(
            id: .draw1To8Rough,
            description: "1-card draws to rough 8-low.",
            plannedDrawCount: 1,
            notes: "8-7-6-5-X, 8-7-6-4-X. Decent draws but make rough 8s."
        ),

        .draw1To9Smooth: Deuce7PreDrawClass(
            id: .draw1To9Smooth,
            description: "Premium 1-card draws to smooth 9-low.",
            plannedDrawCount: 1,
            notes: "9-6-5-4-X, 9-7-5-4-X. Playable draws."
        ),

        .draw1To9Rough: Deuce7PreDrawClass(
            id: .draw1To9Rough,
            description: "1-card draws to rough 9-low.",
            plannedDrawCount: 1,
            notes: "9-8-7-6-X, 9-8-7-5-X. Marginal draws, fold in tough spots."
        ),

        // 2-CARD DRAWS
        .draw2To7or8: Deuce7PreDrawClass(
            id: .draw2To7or8,
            description: "Strong 2-card draws targeting 7-low or 8-low.",
            plannedDrawCount: 2,
            notes: "7-5-3-X-X, 8-4-2-X-X, 6-5-2-X-X. Premium 2-card draws."
        ),

        .draw2To9: Deuce7PreDrawClass(
            id: .draw2To9,
            description: "Medium 2-card draws targeting 9-low.",
            plannedDrawCount: 2,
            notes: "9-5-2-X-X, 7-6-4-X-X, 8-6-3-X-X. Playable 2-card draws."
        ),

        .draw2Weak: Deuce7PreDrawClass(
            id: .draw2Weak,
            description: "Weak 2-card draws with poor cores or one-pair hands.",
            plannedDrawCount: 2,
            notes: "10-8-3-X-X, J-9-4-X-X, or pairs with one low card. Fold most spots."
        ),

        // 3+ CARD DRAWS
        .draw3Keep2Low: Deuce7PreDrawClass(
            id: .draw3Keep2Low,
            description: "3-card draw keeping 2 low cards.",
            plannedDrawCount: 3,
            notes: "7-2-X-X-X, 5-3-X-X-X, 6-4-X-X-X. Weak, defend blinds only."
        ),

        .draw3Keep2Mid: Deuce7PreDrawClass(
            id: .draw3Keep2Mid,
            description: "3-card draw keeping 2 medium cards.",
            plannedDrawCount: 3,
            notes: "9-7-X-X-X, J-5-X-X-X, 10-6-X-X-X. Very weak, rarely played."
        ),

        .draw4: Deuce7PreDrawClass(
            id: .draw4,
            description: "4-card draw keeping 1 low card.",
            plannedDrawCount: 4,
            notes: "2-X-X-X-X, 3-X-X-X-X. Almost never played except forced blinds."
        ),

        .pairLow: Deuce7PreDrawClass(
            id: .pairLow,
            description: "Low pairs (2-2 through 6-6).",
            plannedDrawCount: 2,
            notes: "2-2, 3-3, 4-4, 5-5, 6-6. Break pair and draw 2 or 3, or snow."
        ),

        .pairHigh: Deuce7PreDrawClass(
            id: .pairHigh,
            description: "High pairs (7-7 through K-K).",
            plannedDrawCount: 0,
            notes: "7-7, 8-8, etc. Potential snow bluffs or draw."
        ),

        .trash: Deuce7PreDrawClass(
            id: .trash,
            description: "Complete trash (straights, flushes, trips, quads, full houses).",
            plannedDrawCount: 5,
            notes: "Always fold. Worst possible hands for 2-7 lowball."
        )
    ]

    /// Get class definition by ID
    static func get(_ id: Deuce7PreDrawClassId) -> Deuce7PreDrawClass {
        return allClasses[id]!
    }
}

// MARK: - Pre-Draw Hand Classifier

extension Deuce7HandEvaluator {

    /// Classify a 5-card pre-draw hand into a draw class
    static func classifyPreDraw(_ hand: [Card]) -> Deuce7PreDrawClassId {
        guard hand.count == 5 else {
            return .trash
        }

        let eval = evaluate(hand)

        // Check for made hands (pairs, straights, flushes)
        switch eval.rank {
        case .straightFlush, .quads, .fullHouse, .flush, .straight:
            return .trash

        case .trips:
            return .trash  // Trips are total trash in 2-7

        case .twoPair:
            return .trash  // Two pair is also trash

        case .pair:
            return classifyPair(hand, eval: eval)

        case .highCard:
            return classifyHighCard(hand, eval: eval)
        }
    }

    /// Classify pair hands
    private static func classifyPair(_ hand: [Card], eval: EvaluatedHand) -> Deuce7PreDrawClassId {
        let ranks = hand.map { $0.deuce7Value }
        let rankCounts = Dictionary(grouping: ranks, by: { $0 }).mapValues { $0.count }

        guard let pairRank = rankCounts.first(where: { $0.value == 2 })?.key else {
            return .trash
        }

        // Classify by pair rank
        if pairRank <= 6 {
            // Low pairs (2-2 through 6-6)
            return .pairLow
        } else {
            // High pairs (7-7 through K-K)
            return .pairHigh
        }
    }

    /// Classify high-card (no pair) hands
    private static func classifyHighCard(_ hand: [Card], eval: EvaluatedHand) -> Deuce7PreDrawClassId {
        let kickers = eval.kickers  // Already sorted high to low
        let highCard = kickers[0]
        let second = kickers[1]
        let third = kickers[2]
        let fourth = kickers[3]
        let fifth = kickers[4]

        // PAT HANDS - classify by high card and smoothness
        if highCard == 7 {
            return classify7Low(kickers)
        } else if highCard == 8 {
            return classify8Low(kickers)
        } else if highCard == 9 {
            return classify9Low(kickers)
        } else if highCard == 10 {
            return classify10Low(kickers)
        } else if highCard == 11 {
            return classifyJHigh(kickers)
        } else if highCard == 12 {
            return .patQSnow
        } else if highCard == 13 {
            return .patKSnow
        } else if highCard == 14 {
            return .patTrash  // A-high
        }

        return .trash
    }

    /// Classify 7-low hands
    private static func classify7Low(_ kickers: [Int]) -> Deuce7PreDrawClassId {
        let second = kickers[1]
        let third = kickers[2]
        let fourth = kickers[3]
        let fifth = kickers[4]

        // Premium 7s: 7-5-4-3-2, 7-6-4-3-2
        if (second == 5 && third == 4 && fourth == 3 && fifth == 2) ||
           (second == 6 && third == 4 && fourth == 3 && fifth == 2) {
            return .pat7Premium
        }

        // Other smooth 7s
        return .pat7Smooth
    }

    /// Classify 8-low hands
    private static func classify8Low(_ kickers: [Int]) -> Deuce7PreDrawClassId {
        let second = kickers[1]
        let third = kickers[2]

        // Smooth 8s: second card 6 or lower
        if second <= 6 {
            return .pat8Smooth
        } else {
            // Rough 8s: 8-7-X-X-X
            return .pat8Rough
        }
    }

    /// Classify 9-low hands
    private static func classify9Low(_ kickers: [Int]) -> Deuce7PreDrawClassId {
        let second = kickers[1]
        let third = kickers[2]

        // Smooth 9s: 9-7-X-X-X or better (second <= 7, third <= 6)
        if second <= 7 && third <= 6 {
            return .pat9Smooth
        } else {
            // Rough 9s
            return .pat9Rough
        }
    }

    /// Classify 10-low hands
    private static func classify10Low(_ kickers: [Int]) -> Deuce7PreDrawClassId {
        let second = kickers[1]
        let third = kickers[2]

        // Smooth 10s: 10-7-X-X-X or better
        if second <= 7 && third <= 6 {
            return .pat10Smooth
        } else {
            // Rough 10s
            return .pat10Rough
        }
    }

    /// Classify J-high hands (could be pat snow or draws)
    private static func classifyJHigh(_ kickers: [Int]) -> Deuce7PreDrawClassId {
        let second = kickers[1]
        let third = kickers[2]
        let fourth = kickers[3]
        let fifth = kickers[4]

        // Check if it's a 1-card draw (4 low cards)
        if second <= 9 && third <= 8 && fourth <= 7 && fifth <= 6 {
            // Drawing to 9
            if second <= 8 && third <= 7 && fourth <= 6 {
                // Draw to smooth 9
                return .draw1To9Smooth
            } else {
                // Draw to rough 9
                return .draw1To9Rough
            }
        } else if second == 8 {
            return classify1CardDrawTo8([second, third, fourth, fifth])
        } else if second == 7 {
            return classify1CardDrawTo7([second, third, fourth, fifth])
        } else if second == 6 && third <= 5 && fourth <= 4 && fifth <= 3 {
            // 6-5-4-3 is a premium 7 draw
            return .draw1To7Smooth
        }

        // Check if it's a 2-card draw
        let lowCards = [second, third, fourth, fifth].filter { $0 <= 9 }
        if lowCards.count >= 3 {
            return classify2CardDraw(lowCards)
        } else if lowCards.count == 2 {
            return classify3CardDraw(lowCards)
        } else if lowCards.count == 1 {
            return .draw4
        }

        // J-high snow
        return .patJSnow
    }

    /// Classify 1-card draws to 7
    private static func classify1CardDrawTo7(_ fourCards: [Int]) -> Deuce7PreDrawClassId {
        let highest = fourCards[0]
        let second = fourCards[1]

        // 7-6-5-4 makes rough 7s
        if highest == 7 && second == 6 {
            return .draw1To7Rough
        }

        // Everything else is smooth 7 draws
        return .draw1To7Smooth
    }

    /// Classify 1-card draws to 8
    private static func classify1CardDrawTo8(_ fourCards: [Int]) -> Deuce7PreDrawClassId {
        let highest = fourCards[0]
        let second = fourCards[1]

        // 8-7-6-5 or 8-7-6-4 makes rough 8s
        if highest == 8 && second == 7 {
            return .draw1To8Rough
        }

        // Everything else is smooth 8 draws
        return .draw1To8Smooth
    }

    /// Classify 2-card draws
    private static func classify2CardDraw(_ threeCards: [Int]) -> Deuce7PreDrawClassId {
        let sorted = threeCards.sorted()
        let highest = sorted[2]
        let middle = sorted[1]
        let lowest = sorted[0]

        // Strong cores drawing to 7 or 8
        if highest <= 7 {
            return .draw2To7or8
        } else if highest == 8 && middle <= 6 {
            return .draw2To7or8
        } else if highest == 9 && middle <= 5 {
            // 9-5-X or better can draw to 8
            return .draw2To7or8
        } else if highest == 9 {
            // Drawing to 9
            return .draw2To9
        } else {
            // Weak cores
            return .draw2Weak
        }
    }

    /// Classify 3-card draws
    private static func classify3CardDraw(_ twoCards: [Int]) -> Deuce7PreDrawClassId {
        let sorted = twoCards.sorted()
        let higher = sorted[1]
        let lower = sorted[0]

        // Low cards: keep 2 low cards
        if higher <= 8 && lower <= 6 {
            return .draw3Keep2Low
        } else {
            // Medium/high cards
            return .draw3Keep2Mid
        }
    }

    /// Get a human-readable description of the pre-draw classification
    static func describePreDraw(_ hand: [Card]) -> String {
        let classId = classifyPreDraw(hand)
        let preDrawClass = Deuce7PreDrawClass.get(classId)

        return """
        Pre-Draw Class: \(classId.rawValue)
        Description: \(preDrawClass.description)
        Planned Draw: \(preDrawClass.plannedDrawCount) card\(preDrawClass.plannedDrawCount == 1 ? "" : "s")
        \(preDrawClass.notes.map { "Notes: \($0)" } ?? "")
        """
    }
}
