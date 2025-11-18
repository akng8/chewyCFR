import XCTest
@testable import PokerSolverMetal

final class Deuce7HandEvaluatorTests: XCTestCase {

    // MARK: - Hand Evaluation Tests

    func testEvaluateNuts() {
        // The best possible hand: 7-5-4-3-2
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let eval = Deuce7HandEvaluator.evaluate(hand)
        XCTAssertEqual(eval.rank, .highCard)
        XCTAssertEqual(eval.kickers, [7, 5, 4, 3, 2])
        XCTAssertTrue(Deuce7HandEvaluator.isNuts(hand))
    }

    func testEvaluatePremiumSevenLow() {
        // 7-6-4-3-2
        let hand = [
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .four, suit: .hearts),
            Card(rank: .three, suit: .spades),
            Card(rank: .two, suit: .clubs)
        ]

        let eval = Deuce7HandEvaluator.evaluate(hand)
        XCTAssertEqual(eval.rank, .highCard)
        XCTAssertEqual(eval.kickers, [7, 6, 4, 3, 2])
        XCTAssertFalse(Deuce7HandEvaluator.isNuts(hand))
        XCTAssertTrue(Deuce7HandEvaluator.isPremiumPat(hand))
    }

    func testEvaluateEightLow() {
        // 8-6-4-3-2
        let hand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let eval = Deuce7HandEvaluator.evaluate(hand)
        XCTAssertEqual(eval.rank, .highCard)
        XCTAssertEqual(eval.kickers, [8, 6, 4, 3, 2])
        XCTAssertTrue(Deuce7HandEvaluator.isPremiumPat(hand))
    }

    func testEvaluateNineLow() {
        // 9-7-5-4-2
        let hand = [
            Card(rank: .nine, suit: .hearts),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .four, suit: .spades),
            Card(rank: .two, suit: .hearts)
        ]

        let eval = Deuce7HandEvaluator.evaluate(hand)
        XCTAssertEqual(eval.rank, .highCard)
        XCTAssertEqual(eval.kickers, [9, 7, 5, 4, 2])
        XCTAssertFalse(Deuce7HandEvaluator.isPremiumPat(hand))
    }

    func testEvaluateOnePair() {
        // 8-8-5-3-2 (pair of eights)
        let hand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let eval = Deuce7HandEvaluator.evaluate(hand)
        XCTAssertEqual(eval.rank, .pair)
        XCTAssertEqual(eval.kickers[0], 8)  // Pair value
        XCTAssertTrue(eval.kickers.contains(5))
        XCTAssertTrue(eval.kickers.contains(3))
        XCTAssertTrue(eval.kickers.contains(2))
    }

    func testEvaluateTwoPair() {
        // K-K-9-9-3 (kings and nines)
        let hand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .king, suit: .diamonds),
            Card(rank: .nine, suit: .clubs),
            Card(rank: .nine, suit: .hearts),
            Card(rank: .three, suit: .spades)
        ]

        let eval = Deuce7HandEvaluator.evaluate(hand)
        XCTAssertEqual(eval.rank, .twoPair)
        XCTAssertTrue(eval.kickers.contains(13))  // King
        XCTAssertTrue(eval.kickers.contains(9))   // Nine
        XCTAssertTrue(eval.kickers.contains(3))   // Kicker
    }

    func testEvaluateTrips() {
        // 7-7-7-5-2 (trip sevens)
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let eval = Deuce7HandEvaluator.evaluate(hand)
        XCTAssertEqual(eval.rank, .trips)
        XCTAssertEqual(eval.kickers[0], 7)  // Trip value
    }

    func testEvaluateStraight() {
        // 9-8-7-6-5 (straight - terrible in 2-7!)
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .hearts),
            Card(rank: .five, suit: .spades)
        ]

        let eval = Deuce7HandEvaluator.evaluate(hand)
        XCTAssertEqual(eval.rank, .straight)
    }

    func testEvaluateFlush() {
        // K-9-7-5-3 all spades (flush - terrible in 2-7!)
        let hand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .nine, suit: .spades),
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .spades),
            Card(rank: .three, suit: .spades)
        ]

        let eval = Deuce7HandEvaluator.evaluate(hand)
        XCTAssertEqual(eval.rank, .flush)
    }

    func testEvaluateFullHouse() {
        // 7-7-7-5-5 (sevens full of fives)
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .five, suit: .spades)
        ]

        let eval = Deuce7HandEvaluator.evaluate(hand)
        XCTAssertEqual(eval.rank, .fullHouse)
    }

    func testEvaluateQuads() {
        // 8-8-8-8-2 (quad eights)
        let hand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .eight, suit: .clubs),
            Card(rank: .eight, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let eval = Deuce7HandEvaluator.evaluate(hand)
        XCTAssertEqual(eval.rank, .quads)
    }

    func testEvaluateStraightFlush() {
        // 9♠-8♠-7♠-6♠-5♠ (worst possible hand!)
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .eight, suit: .spades),
            Card(rank: .seven, suit: .spades),
            Card(rank: .six, suit: .spades),
            Card(rank: .five, suit: .spades)
        ]

        let eval = Deuce7HandEvaluator.evaluate(hand)
        XCTAssertEqual(eval.rank, .straightFlush)
    }

    func testEvaluateWheelStraight() {
        // A-5-4-3-2 (wheel straight in 2-7 - still a straight!)
        let hand = [
            Card(rank: .ace, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let eval = Deuce7HandEvaluator.evaluate(hand)
        XCTAssertEqual(eval.rank, .straight)
    }

    // MARK: - Hand Comparison Tests

    func testCompareHighCardHands() {
        // 7-5-4-3-2 beats 8-6-4-3-2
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
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .spades),
            Card(rank: .two, suit: .hearts)
        ]

        let nutsEval = Deuce7HandEvaluator.evaluate(nuts)
        let eightEval = Deuce7HandEvaluator.evaluate(eight)

        XCTAssertGreaterThan(nutsEval, eightEval)
    }

    func testCompareKickers() {
        // 7-5-4-3-2 beats 7-6-4-3-2 (second kicker)
        let hand1 = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let hand2 = [
            Card(rank: .seven, suit: .hearts),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .spades),
            Card(rank: .two, suit: .hearts)
        ]

        let eval1 = Deuce7HandEvaluator.evaluate(hand1)
        let eval2 = Deuce7HandEvaluator.evaluate(hand2)

        XCTAssertGreaterThan(eval1, eval2)
    }

    func testCompareHighCardBeatsPair() {
        // 9-8-7-6-4 (high card) beats any pair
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

        let highCardEval = Deuce7HandEvaluator.evaluate(highCard)
        let pairEval = Deuce7HandEvaluator.evaluate(pair)

        XCTAssertGreaterThan(highCardEval, pairEval)
    }

    func testComparePairBeatsStraight() {
        // Any pair beats any straight
        let pair = [
            Card(rank: .ace, suit: .spades),
            Card(rank: .ace, suit: .diamonds),
            Card(rank: .king, suit: .clubs),
            Card(rank: .queen, suit: .hearts),
            Card(rank: .jack, suit: .spades)
        ]

        let straight = [
            Card(rank: .nine, suit: .hearts),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .spades),
            Card(rank: .five, suit: .hearts)
        ]

        let pairEval = Deuce7HandEvaluator.evaluate(pair)
        let straightEval = Deuce7HandEvaluator.evaluate(straight)

        XCTAssertGreaterThan(pairEval, straightEval)
    }

    func testComparePairs() {
        // Lower pair is better in 2-7
        let lowPair = [
            Card(rank: .two, suit: .spades),
            Card(rank: .two, suit: .diamonds),
            Card(rank: .king, suit: .clubs),
            Card(rank: .queen, suit: .hearts),
            Card(rank: .jack, suit: .spades)
        ]

        let highPair = [
            Card(rank: .ace, suit: .hearts),
            Card(rank: .ace, suit: .clubs),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .five, suit: .spades),
            Card(rank: .four, suit: .hearts)
        ]

        let lowPairEval = Deuce7HandEvaluator.evaluate(lowPair)
        let highPairEval = Deuce7HandEvaluator.evaluate(highPair)

        XCTAssertGreaterThan(lowPairEval, highPairEval)
    }

    func testEqualHands() {
        // Same hand should be equal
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

        let eval1 = Deuce7HandEvaluator.evaluate(hand1)
        let eval2 = Deuce7HandEvaluator.evaluate(hand2)

        XCTAssertEqual(eval1, eval2)
    }

    // MARK: - Draw Recommendation Tests

    func testOptimalDrawForNuts() {
        // Should stand pat with the nuts
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)
        // Returns all cards in order, but with premium pat hand,
        // drawing 0 is optimal (highest card would be 7)
        XCTAssertEqual(discards.first?.rank, .seven)
    }

    func testOptimalDrawForPair() {
        // Should draw the pair first
        let hand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)
        // First two cards to discard should be the pair
        XCTAssertEqual(discards[0].rank, .eight)
        XCTAssertEqual(discards[1].rank, .eight)
    }

    func testOptimalDrawForTwoPair() {
        // Should draw both pairs
        let hand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .king, suit: .diamonds),
            Card(rank: .nine, suit: .clubs),
            Card(rank: .nine, suit: .hearts),
            Card(rank: .three, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)
        // Should discard all four paired cards first
        let discardedRanks = Array(discards.prefix(4)).map { $0.rank }
        XCTAssertTrue(discardedRanks.filter { $0 == .king }.count == 2)
        XCTAssertTrue(discardedRanks.filter { $0 == .nine }.count == 2)
    }

    func testOptimalDrawForTrips() {
        // Should draw all three trips
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)
        // First three cards should be the trips
        let tripCards = Array(discards.prefix(3)).filter { $0.rank == .seven }
        XCTAssertEqual(tripCards.count, 3)
    }

    func testOptimalDrawForFlush() {
        // Should break the flush by discarding highest cards
        let hand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .nine, suit: .spades),
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .spades),
            Card(rank: .three, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)
        // Should discard highest card first (King)
        XCTAssertEqual(discards.first?.rank, .king)
    }

    func testOptimalDrawForStraight() {
        // Should break the straight by discarding highest cards
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .hearts),
            Card(rank: .five, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)
        // Should discard highest card first (Nine)
        XCTAssertEqual(discards.first?.rank, .nine)
    }

    func testOptimalDrawForRoughNine() {
        // 9-8-7-6-4 - should draw high cards
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .hearts),
            Card(rank: .four, suit: .spades)
        ]

        let discards = Deuce7HandEvaluator.optimalDraw(hand)
        // Should prioritize nine, eight, seven
        XCTAssertEqual(discards[0].rank, .nine)
        XCTAssertEqual(discards[1].rank, .eight)
    }

    // MARK: - Hand Strength Tests

    func testHandStrengthNuts() {
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let strength = Deuce7HandEvaluator.handStrength(hand)
        XCTAssertGreaterThan(strength, 0.95)  // Should be very high
    }

    func testHandStrengthPair() {
        let hand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let strength = Deuce7HandEvaluator.handStrength(hand)
        XCTAssertLessThan(strength, 0.9)   // Worse than high card
        XCTAssertGreaterThan(strength, 0.5)  // Better than straight
    }

    func testHandStrengthStraightFlush() {
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .eight, suit: .spades),
            Card(rank: .seven, suit: .spades),
            Card(rank: .six, suit: .spades),
            Card(rank: .five, suit: .spades)
        ]

        let strength = Deuce7HandEvaluator.handStrength(hand)
        XCTAssertLessThan(strength, 0.2)  // Worst possible type
    }

    func testHandStrengthOrdering() {
        // Better hands should have higher strength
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
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .spades),
            Card(rank: .two, suit: .hearts)
        ]

        let nutsStrength = Deuce7HandEvaluator.handStrength(nuts)
        let eightStrength = Deuce7HandEvaluator.handStrength(eight)

        XCTAssertGreaterThan(nutsStrength, eightStrength)
    }

    // MARK: - Special Case Tests

    func testAceLowNoStraight() {
        // A-K-Q-J-9 (no straight, just terrible high card)
        let hand = [
            Card(rank: .ace, suit: .spades),
            Card(rank: .king, suit: .diamonds),
            Card(rank: .queen, suit: .clubs),
            Card(rank: .jack, suit: .hearts),
            Card(rank: .nine, suit: .spades)
        ]

        let eval = Deuce7HandEvaluator.evaluate(hand)
        XCTAssertEqual(eval.rank, .highCard)
        XCTAssertEqual(eval.kickers[0], 14)  // Ace is 14
    }

    func testConsistencyAcrossSuits() {
        // Same ranks, different suits should evaluate the same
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

        let eval1 = Deuce7HandEvaluator.evaluate(hand1)
        let eval2 = Deuce7HandEvaluator.evaluate(hand2)

        XCTAssertEqual(eval1.rank, eval2.rank)
        XCTAssertEqual(eval1.kickers, eval2.kickers)
    }

    func testIsPremiumPatFalseForNine() {
        // 9-low is not premium pat
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .four, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        XCTAssertFalse(Deuce7HandEvaluator.isPremiumPat(hand))
    }

    func testIsPremiumPatFalseForPair() {
        // Even with low pair and low kickers, not premium pat
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        XCTAssertFalse(Deuce7HandEvaluator.isPremiumPat(hand))
    }

    // MARK: - Edge Cases

    func testFullHouseVsQuads() {
        // Quads are worse than full house
        let fullHouse = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .five, suit: .spades)
        ]

        let quads = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .eight, suit: .clubs),
            Card(rank: .eight, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]

        let fullHouseEval = Deuce7HandEvaluator.evaluate(fullHouse)
        let quadsEval = Deuce7HandEvaluator.evaluate(quads)

        XCTAssertGreaterThan(fullHouseEval, quadsEval)
    }

    func testCard2_7Value() {
        // Verify card extension works correctly
        XCTAssertEqual(Card(rank: .ace, suit: .spades).deuce7Value, 14)
        XCTAssertEqual(Card(rank: .king, suit: .hearts).deuce7Value, 13)
        XCTAssertEqual(Card(rank: .two, suit: .clubs).deuce7Value, 2)
    }
}
