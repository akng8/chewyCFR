import XCTest
@testable import PokerSolverMetal

final class Deuce7BucketingTests: XCTestCase {

    // MARK: - Pat Hand Tests (7-Low)

    func testSevenLowPremium() {
        // 7-5-4-3-2 (The Nuts)
        let hand1 = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand1), .sevenLowPremium)

        // 7-6-4-3-2 (Premium 7-low)
        let hand2 = [
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .four, suit: .hearts),
            Card(rank: .three, suit: .spades),
            Card(rank: .two, suit: .clubs)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand2), .sevenLowPremium)
    }

    func testSevenLowGood() {
        // 7-6-5-3-2 (Good 7-low, second kicker > 5)
        let hand = [
            Card(rank: .seven, suit: .hearts),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .three, suit: .spades),
            Card(rank: .two, suit: .hearts)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .sevenLowGood)
    }

    // MARK: - Pat Hand Tests (8-Low)

    func testEightLowPremium() {
        // 8-6-4-3-2 (Premium 8-low)
        let hand1 = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand1), .eightLowPremium)

        // 8-6-5-3-2 (Premium 8-low)
        let hand2 = [
            Card(rank: .eight, suit: .clubs),
            Card(rank: .six, suit: .hearts),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .three, suit: .clubs),
            Card(rank: .two, suit: .hearts)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand2), .eightLowPremium)
    }

    func testEightLowGood() {
        // 8-7-5-4-2 (Good 8-low, second kicker > 6)
        let hand = [
            Card(rank: .eight, suit: .hearts),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .four, suit: .spades),
            Card(rank: .two, suit: .hearts)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .eightLowGood)
    }

    // MARK: - Pat Hand Tests (9-Low)

    func testNineLowStrong() {
        // 9-7-5-4-2 (Strong 9-low, second kicker <= 7)
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .four, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .nineLowStrong)
    }

    func testNineLowMedium() {
        // 9-8-5-4-2 (Medium 9-low, second kicker > 7, third kicker <= 5)
        let hand = [
            Card(rank: .nine, suit: .clubs),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .five, suit: .hearts),
            Card(rank: .four, suit: .spades),
            Card(rank: .two, suit: .clubs)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .nineLowMedium)
    }

    func testNineLowWeak() {
        // 9-8-7-5-3 (Weak 9-low, second kicker > 7, third kicker > 5)
        let hand = [
            Card(rank: .nine, suit: .hearts),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .spades),
            Card(rank: .three, suit: .hearts)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .nineLowWeak)
    }

    // MARK: - Pat Hand Tests (10-Low)

    func testTenLowStrong() {
        // T-7-5-4-2 (Strong 10-low)
        let hand = [
            Card(rank: .ten, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .four, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .tenLowStrong)
    }

    func testTenLowMedium() {
        // T-8-5-4-2 (Medium 10-low)
        let hand = [
            Card(rank: .ten, suit: .clubs),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .five, suit: .hearts),
            Card(rank: .four, suit: .spades),
            Card(rank: .two, suit: .clubs)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .tenLowMedium)
    }

    func testTenLowWeak() {
        // T-8-7-6-3 (Weak 10-low)
        let hand = [
            Card(rank: .ten, suit: .hearts),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .spades),
            Card(rank: .three, suit: .hearts)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .tenLowWeak)
    }

    // MARK: - Pat Hand Tests (J-Low, Q-Low, K-Low, A-Low)

    func testJackLowStrong() {
        // J-9-7-5-2 (Strong J-low)
        let hand = [
            Card(rank: .jack, suit: .spades),
            Card(rank: .nine, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .jackLowStrong)
    }

    func testQueenLowMedium() {
        // Q-J-8-5-2 (Medium Q-low)
        let hand = [
            Card(rank: .queen, suit: .clubs),
            Card(rank: .jack, suit: .diamonds),
            Card(rank: .eight, suit: .hearts),
            Card(rank: .five, suit: .spades),
            Card(rank: .two, suit: .clubs)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .queenLowMedium)
    }

    func testKingLowWeak() {
        // K-Q-J-9-3 (Weak K-low)
        let hand = [
            Card(rank: .king, suit: .hearts),
            Card(rank: .queen, suit: .diamonds),
            Card(rank: .jack, suit: .clubs),
            Card(rank: .nine, suit: .spades),
            Card(rank: .three, suit: .hearts)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .kingLowWeak)
    }

    func testAceLow() {
        // A-K-Q-J-9 (A-high, terrible)
        let hand = [
            Card(rank: .ace, suit: .spades),
            Card(rank: .king, suit: .diamonds),
            Card(rank: .queen, suit: .clubs),
            Card(rank: .jack, suit: .hearts),
            Card(rank: .nine, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .aceLow)
    }

    // MARK: - Drawing Hand Tests (Pairs)

    func testOnePairLow() {
        // 7-7-5-3-2 (Low pair, 2-7)
        let hand1 = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand1), .onePairLow)

        // 2-2-K-Q-J (Low pair value, but awful kickers)
        let hand2 = [
            Card(rank: .two, suit: .hearts),
            Card(rank: .two, suit: .clubs),
            Card(rank: .king, suit: .diamonds),
            Card(rank: .queen, suit: .spades),
            Card(rank: .jack, suit: .hearts)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand2), .onePairLow)
    }

    func testOnePairMid() {
        // 9-9-7-5-3 (Mid pair, 8-J)
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .nine, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .three, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .onePairMid)
    }

    func testOnePairHigh() {
        // K-K-7-5-2 (High pair, Q-A)
        let hand1 = [
            Card(rank: .king, suit: .spades),
            Card(rank: .king, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand1), .onePairHigh)

        // A-A-9-6-3 (Aces)
        let hand2 = [
            Card(rank: .ace, suit: .hearts),
            Card(rank: .ace, suit: .clubs),
            Card(rank: .nine, suit: .diamonds),
            Card(rank: .six, suit: .spades),
            Card(rank: .three, suit: .hearts)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand2), .onePairHigh)
    }

    // MARK: - Drawing Hand Tests (Two Pair)

    func testTwoPairLow() {
        // 7-7-5-5-2 (Both pairs <= 7)
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .twoPairLow)
    }

    func testTwoPairHigh() {
        // K-K-9-9-3 (High pair > 7)
        let hand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .king, suit: .diamonds),
            Card(rank: .nine, suit: .clubs),
            Card(rank: .nine, suit: .hearts),
            Card(rank: .three, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .twoPairHigh)
    }

    // MARK: - Drawing Hand Tests (Made Hands)

    func testTrips() {
        // 8-8-8-5-2 (Three of a kind)
        let hand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .eight, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .trips)
    }

    func testStraight() {
        // 9-8-7-6-5 (Straight - TERRIBLE in 2-7!)
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .hearts),
            Card(rank: .five, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .straight)
    }

    func testFlush() {
        // K-9-7-5-3 all spades (Flush - TERRIBLE in 2-7!)
        let hand = [
            Card(rank: .king, suit: .spades),
            Card(rank: .nine, suit: .spades),
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .spades),
            Card(rank: .three, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .flush)
    }

    func testFullHouse() {
        // 7-7-7-5-5 (Full house)
        let hand = [
            Card(rank: .seven, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .five, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .fullHouse)
    }

    func testQuads() {
        // 8-8-8-8-2 (Four of a kind)
        let hand = [
            Card(rank: .eight, suit: .spades),
            Card(rank: .eight, suit: .diamonds),
            Card(rank: .eight, suit: .clubs),
            Card(rank: .eight, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .quads)
    }

    func testStraightFlush() {
        // 9♠-8♠-7♠-6♠-5♠ (Straight flush - WORST POSSIBLE!)
        let hand = [
            Card(rank: .nine, suit: .spades),
            Card(rank: .eight, suit: .spades),
            Card(rank: .seven, suit: .spades),
            Card(rank: .six, suit: .spades),
            Card(rank: .five, suit: .spades)
        ]
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .straightFlush)
    }

    // MARK: - Edge Cases

    func testWheelStraight() {
        // A-5-4-3-2 (Wheel straight in 2-7)
        let hand = [
            Card(rank: .ace, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ]
        // Should be classified as straight, not A-low
        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand), .straight)
    }

    func testBucketConsistency() {
        // Same logical hand but different suits should give same bucket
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

        XCTAssertEqual(DrawPokerCFRSolver.bucketHand(hand1), DrawPokerCFRSolver.bucketHand(hand2))
    }

    func testAllBucketsUsed() {
        // Verify all 31 buckets can be reached
        var foundBuckets = Set<DrawPokerCFRSolver.HandBucket>()

        // Generate test hands for each bucket type
        let testHands: [(bucket: DrawPokerCFRSolver.HandBucket, hand: [Card])] = [
            (.sevenLowPremium, [Card(rank: .seven, suit: .spades), Card(rank: .five, suit: .diamonds), Card(rank: .four, suit: .clubs), Card(rank: .three, suit: .hearts), Card(rank: .two, suit: .spades)]),
            (.sevenLowGood, [Card(rank: .seven, suit: .hearts), Card(rank: .six, suit: .diamonds), Card(rank: .five, suit: .clubs), Card(rank: .three, suit: .spades), Card(rank: .two, suit: .hearts)]),
            (.eightLowPremium, [Card(rank: .eight, suit: .spades), Card(rank: .six, suit: .diamonds), Card(rank: .four, suit: .clubs), Card(rank: .three, suit: .hearts), Card(rank: .two, suit: .spades)]),
            (.eightLowGood, [Card(rank: .eight, suit: .hearts), Card(rank: .seven, suit: .diamonds), Card(rank: .five, suit: .clubs), Card(rank: .four, suit: .spades), Card(rank: .two, suit: .hearts)]),
            (.nineLowStrong, [Card(rank: .nine, suit: .spades), Card(rank: .seven, suit: .diamonds), Card(rank: .five, suit: .clubs), Card(rank: .four, suit: .hearts), Card(rank: .two, suit: .spades)]),
            (.nineLowMedium, [Card(rank: .nine, suit: .clubs), Card(rank: .eight, suit: .diamonds), Card(rank: .five, suit: .hearts), Card(rank: .four, suit: .spades), Card(rank: .two, suit: .clubs)]),
            (.nineLowWeak, [Card(rank: .nine, suit: .hearts), Card(rank: .eight, suit: .diamonds), Card(rank: .seven, suit: .clubs), Card(rank: .five, suit: .spades), Card(rank: .three, suit: .hearts)]),
            (.tenLowStrong, [Card(rank: .ten, suit: .spades), Card(rank: .seven, suit: .diamonds), Card(rank: .five, suit: .clubs), Card(rank: .four, suit: .hearts), Card(rank: .two, suit: .spades)]),
            (.tenLowMedium, [Card(rank: .ten, suit: .clubs), Card(rank: .eight, suit: .diamonds), Card(rank: .five, suit: .hearts), Card(rank: .four, suit: .spades), Card(rank: .two, suit: .clubs)]),
            (.tenLowWeak, [Card(rank: .ten, suit: .hearts), Card(rank: .eight, suit: .diamonds), Card(rank: .seven, suit: .clubs), Card(rank: .six, suit: .spades), Card(rank: .three, suit: .hearts)]),
            (.jackLowStrong, [Card(rank: .jack, suit: .spades), Card(rank: .nine, suit: .diamonds), Card(rank: .seven, suit: .clubs), Card(rank: .five, suit: .hearts), Card(rank: .two, suit: .spades)]),
            (.jackLowMedium, [Card(rank: .jack, suit: .clubs), Card(rank: .ten, suit: .diamonds), Card(rank: .seven, suit: .hearts), Card(rank: .five, suit: .spades), Card(rank: .two, suit: .clubs)]),
            (.jackLowWeak, [Card(rank: .jack, suit: .hearts), Card(rank: .ten, suit: .diamonds), Card(rank: .nine, suit: .clubs), Card(rank: .six, suit: .spades), Card(rank: .three, suit: .hearts)]),
            (.queenLowStrong, [Card(rank: .queen, suit: .spades), Card(rank: .ten, suit: .diamonds), Card(rank: .seven, suit: .clubs), Card(rank: .five, suit: .hearts), Card(rank: .two, suit: .spades)]),
            (.queenLowMedium, [Card(rank: .queen, suit: .clubs), Card(rank: .jack, suit: .diamonds), Card(rank: .eight, suit: .hearts), Card(rank: .five, suit: .spades), Card(rank: .two, suit: .clubs)]),
            (.queenLowWeak, [Card(rank: .queen, suit: .hearts), Card(rank: .jack, suit: .diamonds), Card(rank: .ten, suit: .clubs), Card(rank: .seven, suit: .spades), Card(rank: .three, suit: .hearts)]),
            (.kingLowStrong, [Card(rank: .king, suit: .spades), Card(rank: .jack, suit: .diamonds), Card(rank: .seven, suit: .clubs), Card(rank: .five, suit: .hearts), Card(rank: .two, suit: .spades)]),
            (.kingLowMedium, [Card(rank: .king, suit: .clubs), Card(rank: .queen, suit: .diamonds), Card(rank: .nine, suit: .hearts), Card(rank: .five, suit: .spades), Card(rank: .two, suit: .clubs)]),
            (.kingLowWeak, [Card(rank: .king, suit: .hearts), Card(rank: .queen, suit: .diamonds), Card(rank: .jack, suit: .clubs), Card(rank: .nine, suit: .spades), Card(rank: .three, suit: .hearts)]),
            (.aceLow, [Card(rank: .ace, suit: .spades), Card(rank: .king, suit: .diamonds), Card(rank: .queen, suit: .clubs), Card(rank: .jack, suit: .hearts), Card(rank: .nine, suit: .spades)]),
            (.onePairLow, [Card(rank: .seven, suit: .spades), Card(rank: .seven, suit: .diamonds), Card(rank: .five, suit: .clubs), Card(rank: .three, suit: .hearts), Card(rank: .two, suit: .spades)]),
            (.onePairMid, [Card(rank: .nine, suit: .spades), Card(rank: .nine, suit: .diamonds), Card(rank: .seven, suit: .clubs), Card(rank: .five, suit: .hearts), Card(rank: .three, suit: .spades)]),
            (.onePairHigh, [Card(rank: .king, suit: .spades), Card(rank: .king, suit: .diamonds), Card(rank: .seven, suit: .clubs), Card(rank: .five, suit: .hearts), Card(rank: .two, suit: .spades)]),
            (.twoPairLow, [Card(rank: .seven, suit: .spades), Card(rank: .seven, suit: .diamonds), Card(rank: .five, suit: .clubs), Card(rank: .five, suit: .hearts), Card(rank: .two, suit: .spades)]),
            (.twoPairHigh, [Card(rank: .king, suit: .spades), Card(rank: .king, suit: .diamonds), Card(rank: .nine, suit: .clubs), Card(rank: .nine, suit: .hearts), Card(rank: .three, suit: .spades)]),
            (.trips, [Card(rank: .eight, suit: .spades), Card(rank: .eight, suit: .diamonds), Card(rank: .eight, suit: .clubs), Card(rank: .five, suit: .hearts), Card(rank: .two, suit: .spades)]),
            (.straight, [Card(rank: .nine, suit: .spades), Card(rank: .eight, suit: .diamonds), Card(rank: .seven, suit: .clubs), Card(rank: .six, suit: .hearts), Card(rank: .five, suit: .spades)]),
            (.flush, [Card(rank: .king, suit: .spades), Card(rank: .nine, suit: .spades), Card(rank: .seven, suit: .spades), Card(rank: .five, suit: .spades), Card(rank: .three, suit: .spades)]),
            (.fullHouse, [Card(rank: .seven, suit: .spades), Card(rank: .seven, suit: .diamonds), Card(rank: .seven, suit: .clubs), Card(rank: .five, suit: .hearts), Card(rank: .five, suit: .spades)]),
            (.quads, [Card(rank: .eight, suit: .spades), Card(rank: .eight, suit: .diamonds), Card(rank: .eight, suit: .clubs), Card(rank: .eight, suit: .hearts), Card(rank: .two, suit: .spades)]),
            (.straightFlush, [Card(rank: .nine, suit: .spades), Card(rank: .eight, suit: .spades), Card(rank: .seven, suit: .spades), Card(rank: .six, suit: .spades), Card(rank: .five, suit: .spades)])
        ]

        for (expectedBucket, hand) in testHands {
            let bucket = DrawPokerCFRSolver.bucketHand(hand)
            XCTAssertEqual(bucket, expectedBucket, "Hand \(hand.map { $0.notation }.joined(separator: " ")) should be \(expectedBucket) but got \(bucket)")
            foundBuckets.insert(bucket)
        }

        XCTAssertEqual(foundBuckets.count, 31, "Should be able to reach all 31 buckets")
    }

    // MARK: - Performance Tests

    func testBucketingPerformance() {
        // Generate random hands and measure bucketing speed
        measure {
            for _ in 0..<10000 {
                let hand = Array(Card.allCards.shuffled().prefix(5))
                _ = DrawPokerCFRSolver.bucketHand(hand)
            }
        }
    }
}
