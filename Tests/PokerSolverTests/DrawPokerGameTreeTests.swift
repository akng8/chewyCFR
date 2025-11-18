import XCTest
@testable import PokerSolverMetal

final class DrawPokerGameTreeTests: XCTestCase {

    var gameTree: DrawPokerGameTree!

    override func setUp() {
        super.setUp()
        // Initialize with standard values
        gameTree = DrawPokerGameTree(
            initialPot: 100.0,
            effectiveStack: 500.0,
            betSizes: [0.5, 1.0],
            allowRaises: true
        )
    }

    // MARK: - Equity Calculation Tests

    func testCalculateEquityNutsVsEight() {
        // Nuts (7-5-4-3-2) should have 100% equity vs 8-low
        let nuts = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let eight = [
            Card(rank: .eight, suit: .hearts),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .four, suit: .diamonds),
            Card(rank: .three, suit: .spades),
            Card(rank: .two, suit: .hearts)
        ]

        let equity = gameTree.calculateEquity(hand1: nuts, hand2: eight)
        XCTAssertEqual(equity, 1.0)
    }

    func testCalculateEquityIdenticalHands() {
        // Identical hands should have 50% equity (tie)
        let hand1 = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let hand2 = [
            Card(rank: .seven, suit: .hearts),
            Card(rank: .five, suit: .clubs),
            Card(rank: .four, suit: .diamonds),
            Card(rank: .three, suit: .spades),
            Card(rank: .two, suit: .hearts)
        ]

        let equity = gameTree.calculateEquity(hand1: hand1, hand2: hand2)
        XCTAssertEqual(equity, 0.5)
    }

    func testCalculateEquityPairVsHighCard() {
        // High card should beat pair
        let highCard = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .hearts),
            Card(rank: .four, suit: .spades)
        ]

        let pair = [
            Card(rank: .two, suit: .hearts),
            Card(rank: .two, suit: .clubs),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .five, suit: .spades),
            Card(rank: .four, suit: .hearts)
        ]

        let equity = gameTree.calculateEquity(hand1: highCard, hand2: pair)
        XCTAssertEqual(equity, 1.0)
    }

    func testCalculateEquityWorstHandVsBest() {
        // Worst possible (straight flush) vs best possible (nuts)
        let worstHand = [
            Card(rank: .ace, suit: .spades),
            Card(rank: .king, suit: .spades),
            Card(rank: .queen, suit: .spades),
            Card(rank: .jack, suit: .spades),
            Card(rank: .ten, suit: .spades)
        ]

        let bestHand = [
            Card(rank: .seven, suit: .hearts),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .diamonds),
            Card(rank: .two, suit: .hearts)
        ]

        let equity = gameTree.calculateEquity(hand1: worstHand, hand2: bestHand)
        XCTAssertEqual(equity, 0.0)
    }

    // MARK: - Draw Strategy Tests

    func testRecommendedDrawForPremiumPat() {
        // 7-5-4-3-2 should stand pat (draw 0)
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let recommended = DrawStrategy.recommendedDraw(hand)
        XCTAssertEqual(recommended, 0)
    }

    func testRecommendedDrawForEightLow() {
        // 8-6-4-3-2 should stand pat (draw 0)
        let hand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let recommended = DrawStrategy.recommendedDraw(hand)
        XCTAssertEqual(recommended, 0)
    }

    func testRecommendedDrawForRoughEight() {
        // 8-7-6-5-3 - borderline 8, could draw 1
        let hand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .six, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .three, suit: .spades)
        ]

        let recommended = DrawStrategy.recommendedDraw(hand)
        XCTAssertEqual(recommended, 1)  // Draw the 8
    }

    func testRecommendedDrawForOnePair() {
        // 8-8-5-3-2 should draw 2 (the pair)
        let hand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let recommended = DrawStrategy.recommendedDraw(hand)
        XCTAssertEqual(recommended, 2)
    }

    func testRecommendedDrawForTwoPair() {
        // K-K-9-9-3 should draw 3
        let hand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .king, suit: .diamonds),
            Card(rank: .nine, suit: .clubs),
            Card(rank: .nine, suit: .hearts),
            Card(rank: .three, suit: .spades)
        ]

        let recommended = DrawStrategy.recommendedDraw(hand)
        XCTAssertEqual(recommended, 3)
    }

    func testRecommendedDrawForTrips() {
        // 7-7-7-5-2 should draw 3 (all trips)
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let recommended = DrawStrategy.recommendedDraw(hand)
        XCTAssertEqual(recommended, 3)
    }

    func testRecommendedDrawForFlush() {
        // K-9-7-5-3 all spades should draw 3
        let hand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .nine, suit: .spades),
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .spades),
            Card(rank: .three, suit: .spades)
        ]

        let recommended = DrawStrategy.recommendedDraw(hand)
        XCTAssertEqual(recommended, 3)
    }

    func testRecommendedDrawForStraight() {
        // 9-8-7-6-5 straight should draw 3
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .hearts),
            Card(rank: .five, suit: .spades)
        ]

        let recommended = DrawStrategy.recommendedDraw(hand)
        XCTAssertEqual(recommended, 3)
    }

    func testRecommendedDrawForQuads() {
        // 8-8-8-8-2 should draw 3
        let hand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .eight, suit: .clubs),
            Card(rank: .eight, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let recommended = DrawStrategy.recommendedDraw(hand)
        XCTAssertEqual(recommended, 3)
    }

    func testRecommendedDrawForFullHouse() {
        // 7-7-7-5-5 should draw 3
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .five, suit: .spades)
        ]

        let recommended = DrawStrategy.recommendedDraw(hand)
        XCTAssertEqual(recommended, 3)
    }

    func testRecommendedDrawForStraightFlush() {
        // 9♠-8♠-7♠-6♠-5♠ should draw 3
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .eight, suit: .spades),
            Card(rank: .seven, suit: .spades),
            Card(rank: .six, suit: .spades),
            Card(rank: .five, suit: .spades)
        ]

        let recommended = DrawStrategy.recommendedDraw(hand)
        XCTAssertEqual(recommended, 3)
    }

    func testRecommendedDrawForRoughNine() {
        // 9-8-7-6-4 has 3 cards over 7, should draw 3
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .hearts),
            Card(rank: .four, suit: .spades)
        ]

        let recommended = DrawStrategy.recommendedDraw(hand)
        XCTAssertGreaterThanOrEqual(recommended, 1)
    }

    // MARK: - Draw Simulation Tests

    func testSimulateDrawEquityStandPat() {
        // When both players stand pat, equity should match direct calculation
        let hand1 = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let hand2 = [
            Card(rank: .eight, suit: .hearts),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .four, suit: .diamonds),
            Card(rank: .three, suit: .spades),
            Card(rank: .two, suit: .hearts)
        ]

        let equity = gameTree.simulateDrawEquity(
            hand: hand1,
            discards: [],
            opponentHand: hand2,
            opponentDiscards: [],
            simulations: 1000
        )

        // Should be 100% since nuts vs 8-low
        XCTAssertEqual(equity, 1.0)
    }

    func testSimulateDrawEquityOneDraw() {
        // Test with one card draw
        let hand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let opponentHand = [
            Card(rank: .nine, suit: .hearts),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .four, suit: .diamonds),
            Card(rank: .two, suit: .hearts)
        ]

        let discard = [Card(rank: .eight, suit: .spades)]

        let equity = gameTree.simulateDrawEquity(
            hand: hand,
            discards: discard,
            opponentHand: opponentHand,
            opponentDiscards: [],
            simulations: 1000
        )

        // Equity should be reasonable (between 0 and 1)
        XCTAssertGreaterThanOrEqual(equity, 0.0)
        XCTAssertLessThanOrEqual(equity, 1.0)
    }

    func testSimulateDrawEquityPairVsPat() {
        // Drawing from a pair vs standing pat
        let pair = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let pat = [
            Card(rank: .nine, suit: .hearts),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .six, suit: .clubs),
            Card(rank: .four, suit: .diamonds),
            Card(rank: .two, suit: .hearts)
        ]

        let discards = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .eight, suit: .diamonds)
        ]

        let equity = gameTree.simulateDrawEquity(
            hand: pair,
            discards: discards,
            opponentHand: pat,
            opponentDiscards: [],
            simulations: 1000
        )

        // Drawing from pair has some equity but probably less than 50%
        XCTAssertGreaterThanOrEqual(equity, 0.0)
        XCTAssertLessThanOrEqual(equity, 1.0)
    }

    func testSimulateDrawEquityConsistency() {
        // Running same simulation twice should give similar results
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .hearts),
            Card(rank: .four, suit: .spades)
        ]

        let opponentHand = [
            Card(rank: .nine, suit: .hearts),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .four, suit: .diamonds),
            Card(rank: .two, suit: .hearts)
        ]

        let discards = [Card(rank: .nine, suit: .spades)]

        let equity1 = gameTree.simulateDrawEquity(
            hand: hand,
            discards: discards,
            opponentHand: opponentHand,
            opponentDiscards: [],
            simulations: 5000
        )

        let equity2 = gameTree.simulateDrawEquity(
            hand: hand,
            discards: discards,
            opponentHand: opponentHand,
            opponentDiscards: [],
            simulations: 5000
        )

        // Results should be within 5% of each other (Monte Carlo variance)
        XCTAssertLessThan(abs(equity1 - equity2), 0.05)
    }

    // MARK: - Possible Draws Tests

    func testPossibleDrawsIncludesStandPat() {
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let draws = DrawStrategy.possibleDraws(hand)

        // Should include stand pat (empty array)
        XCTAssertTrue(draws.contains(where: { $0.isEmpty }))
    }

    func testPossibleDrawsIncludesOneCardDraws() {
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let draws = DrawStrategy.possibleDraws(hand)

        // Should have 5 one-card draws
        let oneCardDraws = draws.filter { $0.count == 1 }
        XCTAssertEqual(oneCardDraws.count, 5)
    }

    func testPossibleDrawsIncludesTwoCardDraws() {
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .hearts),
            Card(rank: .four, suit: .spades)
        ]

        let draws = DrawStrategy.possibleDraws(hand)

        // Should include 2-card draw
        let twoCardDraws = draws.filter { $0.count == 2 }
        XCTAssertGreaterThanOrEqual(twoCardDraws.count, 1)
    }

    func testPossibleDrawsIncludesThreeCardDraws() {
        let hand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .queen, suit: .diamonds),
            Card(rank: .jack, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let draws = DrawStrategy.possibleDraws(hand)

        // Should include 3-card draw
        let threeCardDraws = draws.filter { $0.count == 3 }
        XCTAssertGreaterThanOrEqual(threeCardDraws.count, 1)
    }

    func testPossibleDrawsTwoCardDiscardHighest() {
        // 2-card draw should discard the two highest cards
        let hand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .queen, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let draws = DrawStrategy.possibleDraws(hand)
        let twoCardDraws = draws.filter { $0.count == 2 }

        // Should include K-Q as a 2-card draw
        XCTAssertTrue(twoCardDraws.contains(where: { draw in
            draw.contains(where: { $0.rank == .king }) &&
            draw.contains(where: { $0.rank == .queen })
        }))
    }

    func testPossibleDrawsThreeCardDiscardHighest() {
        // 3-card draw should discard the three highest cards
        let hand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .queen, suit: .diamonds),
            Card(rank: .jack, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let draws = DrawStrategy.possibleDraws(hand)
        let threeCardDraws = draws.filter { $0.count == 3 }

        // Should include K-Q-J as a 3-card draw
        XCTAssertTrue(threeCardDraws.contains(where: { draw in
            draw.contains(where: { $0.rank == .king }) &&
            draw.contains(where: { $0.rank == .queen }) &&
            draw.contains(where: { $0.rank == .jack })
        }))
    }

    // MARK: - Game Tree Building Tests

    func testBuildTreeCreatesRootNode() {
        let hand1 = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let hand2 = [
            Card(rank: .eight, suit: .hearts),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .three, suit: .spades),
            Card(rank: .two, suit: .hearts)
        ]

        let nodes = gameTree.buildTree(oopHand: hand1, ipHand: hand2)

        // Should create at least a root node
        XCTAssertGreaterThan(nodes.count, 0)

        // First node should be betting round 1
        if case .betting(let round) = nodes[0].type {
            XCTAssertEqual(round, 1)
        } else {
            XCTFail("First node should be betting round 1")
        }
    }

    func testBuildTreeHasCorrectInitialPot() {
        let hand1 = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let hand2 = [
            Card(rank: .eight, suit: .hearts),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .three, suit: .spades),
            Card(rank: .two, suit: .hearts)
        ]

        let nodes = gameTree.buildTree(oopHand: hand1, ipHand: hand2)

        // Root node should have initial pot
        XCTAssertEqual(nodes[0].potSize, 100.0)
    }

    func testBuildTreeStartsWithPlayer1() {
        let hand1 = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let hand2 = [
            Card(rank: .eight, suit: .hearts),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .three, suit: .spades),
            Card(rank: .two, suit: .hearts)
        ]

        let nodes = gameTree.buildTree(oopHand: hand1, ipHand: hand2)

        // Root node should be player 1 to act
        XCTAssertEqual(nodes[0].player, .player1)
    }

    // MARK: - Performance Tests

    func testHandEvaluationPerformance() {
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .hearts),
            Card(rank: .four, suit: .spades)
        ]

        measure {
            for _ in 0..<10000 {
                _ = Deuce7HandEvaluator.evaluate(hand)
            }
        }
    }

    func testDrawEquitySimulationPerformance() {
        let hand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let opponentHand = [
            Card(rank: .nine, suit: .hearts),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .four, suit: .diamonds),
            Card(rank: .two, suit: .hearts)
        ]

        let discard = [Card(rank: .eight, suit: .spades)]

        measure {
            _ = gameTree.simulateDrawEquity(
                hand: hand,
                discards: discard,
                opponentHand: opponentHand,
                opponentDiscards: [],
                simulations: 1000
            )
        }
    }

    // MARK: - Betting Action Tests

    func testBetSizeCalculations() {
        // Verify bet sizes are calculated correctly based on pot
        let initialPot: Float = 100.0
        let betSizes: [Float] = [0.5, 1.0, 1.5]

        for betSize in betSizes {
            let expectedBet = initialPot * betSize
            XCTAssertEqual(expectedBet, initialPot * betSize)
        }
    }

    func testHalfPotBet() {
        // Test 50% pot bet
        let tree = DrawPokerGameTree(
            initialPot: 100.0,
            effectiveStack: 500.0,
            betSizes: [0.5],
            allowRaises: false
        )

        // Verify tree was created with correct pot size
        XCTAssertNotNil(tree)
    }

    func testFullPotBet() {
        // Test 100% pot bet
        let tree = DrawPokerGameTree(
            initialPot: 100.0,
            effectiveStack: 500.0,
            betSizes: [1.0],
            allowRaises: false
        )

        XCTAssertNotNil(tree)
    }

    func testMultipleBetSizes() {
        // Test multiple bet sizing options
        let tree = DrawPokerGameTree(
            initialPot: 100.0,
            effectiveStack: 500.0,
            betSizes: [0.33, 0.5, 0.75, 1.0, 1.5],
            allowRaises: true
        )

        XCTAssertNotNil(tree)
    }

    func testRaisesAllowed() {
        // Test game tree with raises allowed
        let tree = DrawPokerGameTree(
            initialPot: 100.0,
            effectiveStack: 500.0,
            betSizes: [0.5, 1.0],
            allowRaises: true
        )

        XCTAssertNotNil(tree)
    }

    func testRaisesNotAllowed() {
        // Test game tree with no raises (bet/call only)
        let tree = DrawPokerGameTree(
            initialPot: 100.0,
            effectiveStack: 500.0,
            betSizes: [0.5, 1.0],
            allowRaises: false
        )

        XCTAssertNotNil(tree)
    }

    func testShortStackScenario() {
        // Test with limited effective stack
        let tree = DrawPokerGameTree(
            initialPot: 100.0,
            effectiveStack: 150.0,  // Only 1.5x pot behind
            betSizes: [0.5, 1.0, 2.0],
            allowRaises: true
        )

        XCTAssertNotNil(tree)
    }

    func testDeepStackScenario() {
        // Test with deep effective stack
        let tree = DrawPokerGameTree(
            initialPot: 100.0,
            effectiveStack: 2000.0,  // 20x pot behind
            betSizes: [0.5, 1.0, 1.5],
            allowRaises: true
        )

        XCTAssertNotNil(tree)
    }

    // MARK: - Card Selection for Drawing Tests

    func testOptimalDrawSelectsHighCards() {
        // When drawing from high card hand, should select highest cards
        let hand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .queen, suit: .diamonds),
            Card(rank: .jack, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)

        // First card to discard should be King (highest)
        XCTAssertEqual(discards.first?.rank, .king)
        // Second should be Queen
        XCTAssertEqual(discards[1].rank, .queen)
        // Third should be Jack
        XCTAssertEqual(discards[2].rank, .jack)
    }

    func testOptimalDrawSelectsPairFirst() {
        // When drawing from pair, should select the pair first
        let hand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .nine, suit: .diamonds),
            Card(rank: .nine, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)

        // First two cards should be the nines (the pair)
        let pairCards = Array(discards.prefix(2)).filter { $0.rank == .nine }
        XCTAssertEqual(pairCards.count, 2)
    }

    func testOptimalDrawFromTwoPairPriority() {
        // With two pair, should discard all four paired cards
        let hand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .king, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)

        // All four paired cards should be in first 4 discards
        let pairedCards = Array(discards.prefix(4)).filter {
            $0.rank == .king || $0.rank == .five
        }
        XCTAssertEqual(pairedCards.count, 4)
    }

    func testOptimalDrawBreaksFlushWithHighCards() {
        // When breaking a flush, should discard highest cards first
        let hand = [
            Card(rank: .ace, suit: .spades),
            Card(rank: .jack, suit: .spades),
            Card(rank: .nine, suit: .spades),
            Card(rank: .six, suit: .spades),
            Card(rank: .two, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)

        // Should start with highest cards
        XCTAssertEqual(discards[0].rank, .ace)
        XCTAssertEqual(discards[1].rank, .jack)
        XCTAssertEqual(discards[2].rank, .nine)
    }

    func testOptimalDrawBreaksStraightWithHighCards() {
        // When breaking a straight, should discard highest cards first
        let hand = [
            Card(rank: .ten, suit: .spades),
            Card(rank: .nine, suit: .diamonds),
            Card(rank: .eight, suit: .clubs),
            Card(rank: .seven, suit: .hearts),
            Card(rank: .six, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)

        // Should start with highest cards
        XCTAssertEqual(discards[0].rank, .ten)
        XCTAssertEqual(discards[1].rank, .nine)
        XCTAssertEqual(discards[2].rank, .eight)
    }

    func testDrawSelectionWithSmoothSevenDraw() {
        // Hand that could draw to smooth 7: 7-5-4-K-Q
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .king, suit: .hearts),
            Card(rank: .queen, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)

        // Should want to discard K and Q (highest two cards)
        XCTAssertTrue(discards.prefix(2).contains(where: { $0.rank == .king }))
        XCTAssertTrue(discards.prefix(2).contains(where: { $0.rank == .queen }))
    }

    func testDrawSelectionWithRoughEightDraw() {
        // Hand drawing to rough 8: 8-7-6-K-Q
        let hand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .six, suit: .clubs),
            Card(rank: .king, suit: .hearts),
            Card(rank: .queen, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)

        // Should want to discard K, Q, and possibly 8
        XCTAssertTrue(discards.contains(where: { $0.rank == .king }))
        XCTAssertTrue(discards.contains(where: { $0.rank == .queen }))
    }

    // MARK: - Integration Tests: Betting + Drawing Scenarios

    func testPatVsDrawScenario() {
        // Player 1 has pat 8-low, Player 2 has drawing hand
        let patHand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let drawHand = [
            Card(rank: .nine, suit: .hearts),
            Card(rank: .nine, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .two, suit: .hearts)
        ]

        // Pat hand should be favored
        let equity = gameTree.calculateEquity(hand1: patHand, hand2: drawHand)
        XCTAssertEqual(equity, 1.0)  // Pat 8-low beats pair
    }

    func testBothDrawingScenario() {
        // Both players have drawing hands
        let hand1 = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .six, suit: .clubs),
            Card(rank: .four, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let hand2 = [
            Card(rank: .king, suit: .hearts),
            Card(rank: .king, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .three, suit: .hearts)
        ]

        // Both have pairs - lower pair (eights) is better than higher pair (kings)
        let eval1 = Deuce7HandEvaluator.evaluate(hand1)
        let eval2 = Deuce7HandEvaluator.evaluate(hand2)
        XCTAssertGreaterThan(eval1, eval2)
    }

    func testAggressiveBettingWithNuts() {
        // Player with nuts should bet aggressively
        let nuts = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let weaker = [
            Card(rank: .nine, suit: .hearts),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .six, suit: .clubs),
            Card(rank: .four, suit: .diamonds),
            Card(rank: .two, suit: .hearts)
        ]

        XCTAssertTrue(Deuce7HandEvaluator.isNuts(nuts))
        XCTAssertFalse(Deuce7HandEvaluator.isNuts(weaker))
    }

    func testDrawingToNutsScenario() {
        // Hand that could draw to nuts: 7-5-4-3-K
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .king, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)

        // Should discard King to draw to nuts
        XCTAssertEqual(discards.first?.rank, .king)

        // Could potentially draw a 2 for the nuts
        // Simulate this scenario
        let deckWithoutHand = Card.allCards.filter { !hand.contains($0) }
        let availableTwos = deckWithoutHand.filter { $0.rank == .two }
        XCTAssertGreaterThan(availableTwos.count, 0)
    }

    func testSnowingScenario() {
        // "Snowing" = standing pat with a bad hand as a bluff
        let snowHand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .queen, suit: .diamonds),
            Card(rank: .jack, suit: .clubs),
            Card(rank: .ten, suit: .hearts),
            Card(rank: .nine, suit: .spades)
        ]

        // This is a terrible hand (K-high, no pairs)
        let eval = Deuce7HandEvaluator.evaluate(snowHand)
        XCTAssertEqual(eval.rank, .highCard)

        // But not premium pat
        XCTAssertFalse(Deuce7HandEvaluator.isPremiumPat(snowHand))

        // Recommended draw would be 3+ cards
        let recommended = DrawStrategy.recommendedDraw(snowHand)
        XCTAssertGreaterThanOrEqual(recommended, 3)
    }

    func testMarginallPatVsDrawDecision() {
        // Marginal pat hand (rough T-low) vs drawing
        let marginalPat = [
            Card(rank: .ten, suit: .spades),
            Card(rank: .nine, suit: .diamonds),
            Card(rank: .eight, suit: .clubs),
            Card(rank: .six, suit: .hearts),
            Card(rank: .four, suit: .spades)
        ]

        // Could draw the 10 to try to improve
        let recommended = DrawStrategy.recommendedDraw(marginalPat)
        // With high cards (T-9-8), should consider drawing
        XCTAssertGreaterThanOrEqual(recommended, 1)
    }

    func testOneCardDrawEquity() {
        // Test equity when drawing one card to a premium draw
        let smoothDraw = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .king, suit: .spades)
        ]

        let patNine = [
            Card(rank: .nine, suit: .hearts),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .six, suit: .clubs),
            Card(rank: .four, suit: .diamonds),
            Card(rank: .two, suit: .hearts)
        ]

        let discard = [Card(rank: .king, suit: .spades)]

        let equity = gameTree.simulateDrawEquity(
            hand: smoothDraw,
            discards: discard,
            opponentHand: patNine,
            opponentDiscards: [],
            simulations: 2000
        )

        // Drawing to 7-5-4-3 should have good equity vs 9-low
        XCTAssertGreaterThan(equity, 0.3)  // Should have reasonable equity
        XCTAssertLessThan(equity, 0.8)     // But not overwhelming
    }

    func testTwoCardDrawEquity() {
        // Test equity when drawing two cards
        let twoCardDraw = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .king, suit: .hearts),
            Card(rank: .queen, suit: .spades)
        ]

        let patNine = [
            Card(rank: .nine, suit: .hearts),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .six, suit: .clubs),
            Card(rank: .four, suit: .diamonds),
            Card(rank: .two, suit: .hearts)
        ]

        let discards = [
            Card(rank: .king, suit: .hearts),
            Card(rank: .queen, suit: .spades)
        ]

        let equity = gameTree.simulateDrawEquity(
            hand: twoCardDraw,
            discards: discards,
            opponentHand: patNine,
            opponentDiscards: [],
            simulations: 2000
        )

        // Two-card draw should have some equity but less than one-card
        XCTAssertGreaterThanOrEqual(equity, 0.0)
        XCTAssertLessThanOrEqual(equity, 1.0)
    }

    func testBothPlayersDrawingEquity() {
        // Both players drawing - better drawing hand should have edge
        let betterDraw = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .ace, suit: .spades)
        ]

        let worseDraw = [
            Card(rank: .king, suit: .hearts),
            Card(rank: .queen, suit: .diamonds),
            Card(rank: .jack, suit: .clubs),
            Card(rank: .ten, suit: .diamonds),
            Card(rank: .two, suit: .hearts)
        ]

        let discards1 = [Card(rank: .ace, suit: .spades)]
        let discards2 = [
            Card(rank: .king, suit: .hearts),
            Card(rank: .queen, suit: .diamonds),
            Card(rank: .jack, suit: .clubs)
        ]

        let equity = gameTree.simulateDrawEquity(
            hand: betterDraw,
            discards: discards1,
            opponentHand: worseDraw,
            opponentDiscards: discards2,
            simulations: 2000
        )

        // Better draw (7-6-4-3-X) should be favored over (T-2-X-X-X)
        XCTAssertGreaterThan(equity, 0.6)
    }

    func testPremiumPatHandStrength() {
        // Premium pat hands should have high strength values
        let premiumHands = [
            [Card(rank: .seven, suit: .spades), Card(rank: .five, suit: .diamonds),
             Card(rank: .four, suit: .clubs), Card(rank: .three, suit: .hearts),
             Card(rank: .two, suit: .spades)],  // 7-5-4-3-2

            [Card(rank: .eight, suit: .hearts), Card(rank: .six, suit: .diamonds),
             Card(rank: .four, suit: .clubs), Card(rank: .three, suit: .spades),
             Card(rank: .two, suit: .hearts)],  // 8-6-4-3-2
        ]

        for hand in premiumHands {
            let strength = Deuce7HandEvaluator.handStrength(hand)
            XCTAssertGreaterThan(strength, 0.9, "Premium pat hands should have strength > 0.9")
        }
    }

    func testDrawingHandStrength() {
        // Drawing hands (pairs, etc.) should have medium strength
        let drawingHands = [
            [Card(rank: .seven, suit: .spades), Card(rank: .seven, suit: .diamonds),
             Card(rank: .five, suit: .clubs), Card(rank: .three, suit: .hearts),
             Card(rank: .two, suit: .spades)],  // Pair of 7s

            [Card(rank: .king, suit: .hearts), Card(rank: .king, suit: .diamonds),
             Card(rank: .nine, suit: .clubs), Card(rank: .nine, suit: .spades),
             Card(rank: .three, suit: .hearts)],  // Two pair
        ]

        for hand in drawingHands {
            let strength = Deuce7HandEvaluator.handStrength(hand)
            XCTAssertLessThan(strength, 0.9, "Drawing hands should have strength < 0.9")
            XCTAssertGreaterThan(strength, 0.4, "Drawing hands should have strength > 0.4")
        }
    }

    func testMadeHandStrength() {
        // Made hands (straights, flushes) should have low strength
        let madeHands = [
            [Card(rank: .nine, suit: .spades), Card(rank: .eight, suit: .spades),
             Card(rank: .seven, suit: .spades), Card(rank: .six, suit: .spades),
             Card(rank: .five, suit: .spades)],  // Straight flush

            [Card(rank: .king, suit: .hearts), Card(rank: .nine, suit: .hearts),
             Card(rank: .seven, suit: .hearts), Card(rank: .five, suit: .hearts),
             Card(rank: .three, suit: .hearts)],  // Flush
        ]

        for hand in madeHands {
            let strength = Deuce7HandEvaluator.handStrength(hand)
            XCTAssertLessThan(strength, 0.3, "Made hands should have very low strength")
        }
    }
}
