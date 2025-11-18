import XCTest
@testable import PokerSolverMetal

/// Comprehensive tests for 2-7 Single Draw action generation and betting logic
final class DrawPokerActionTests: XCTestCase {

    var solver: DrawPokerCFRSolver!

    override func setUp() {
        super.setUp()
        // Initialize with standard game parameters
        solver = DrawPokerCFRSolver(
            smallBlind: 0.5,
            bigBlind: 1.0,
            ante: 0.0,
            effectiveStack: 100.0,
            preDrawRaiseSize: 2.0,
            postDrawBetSizes: [0.5, 1.0],
            maxRaises: 4,
            useGPU: false  // Use CPU for deterministic tests
        )
    }

    // MARK: - Pre-Draw Action Tests

    func testPreDrawInitialActions() {
        // SB acts first pre-draw, should be able to fold, call, or raise
        let history: [DrawPokerCFRSolver.InfoSet.Action] = []
        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertEqual(actions.count, 3, "SB should have 3 options: fold, call, raise")
        XCTAssertTrue(actions.contains(.fold), "SB can fold")
        XCTAssertTrue(actions.contains(.call), "SB can call to 1BB")
        XCTAssertTrue(actions.contains(.raise), "SB can raise")
    }

    func testPreDrawAfterCall() {
        // History: SB calls (now both have 1BB in)
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [.call]
        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertEqual(actions.count, 2, "BB should be able to check or bet")
        XCTAssertTrue(actions.contains(.check), "BB can check")
        XCTAssertTrue(actions.contains(.bet), "BB can bet")
    }

    func testPreDrawAfterRaise() {
        // History: SB raises
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [.raise]
        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertEqual(actions.count, 3, "BB facing raise should have 3 options")
        XCTAssertTrue(actions.contains(.fold), "BB can fold")
        XCTAssertTrue(actions.contains(.call), "BB can call the raise")
        XCTAssertTrue(actions.contains(.raise), "BB can re-raise")
    }

    func testPreDrawCheckCheck() {
        // History: SB calls, BB checks (check-check scenario)
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [.call, .check]

        // Pre-draw betting should be complete
        XCTAssertTrue(solver.isPreDrawBettingCompletePublic(history: history),
                     "Check-check should complete pre-draw betting")

        // Next actions should be draw actions
        XCTAssertTrue(solver.needsDrawActionPublic(history: history),
                     "Should need draw action after check-check")
    }

    func testPreDrawBetCall() {
        // History: SB raises, BB calls
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [.raise, .call]

        // Pre-draw betting should be complete
        XCTAssertTrue(solver.isPreDrawBettingCompletePublic(history: history),
                     "Bet-call should complete pre-draw betting")

        // Next actions should be draw actions
        XCTAssertTrue(solver.needsDrawActionPublic(history: history),
                     "Should need draw action after bet-call")
    }

    func testPreDrawMaxRaises() {
        // History: Multiple raises hitting the cap (maxRaises = 4)
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .raise,  // SB raises (1)
            .raise,  // BB re-raises (2)
            .raise,  // SB 3-bets (3)
            .raise   // BB 4-bets (4) - at cap
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertEqual(actions.count, 2, "At raise cap, should only have fold/call")
        XCTAssertTrue(actions.contains(.fold), "Can fold")
        XCTAssertTrue(actions.contains(.call), "Can call")
        XCTAssertFalse(actions.contains(.raise), "Cannot raise beyond cap")
    }

    // MARK: - Draw Action Tests

    func testDrawActionsAvailable() {
        // After pre-draw betting completes, draw actions should be available
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [.call, .check]
        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertEqual(actions.count, 4, "Should have 4 draw options: 0, 1, 2, 3 cards")
        XCTAssertTrue(actions.contains(.draw(0)), "Can stand pat (draw 0)")
        XCTAssertTrue(actions.contains(.draw(1)), "Can draw 1 card")
        XCTAssertTrue(actions.contains(.draw(2)), "Can draw 2 cards")
        XCTAssertTrue(actions.contains(.draw(3)), "Can draw 3 cards")
    }

    func testDrawPhaseProgression() {
        // Pre-draw betting -> OOP draws -> IP draws -> Post-draw betting
        var history: [DrawPokerCFRSolver.InfoSet.Action] = [.call, .check]

        // OOP should draw first
        XCTAssertTrue(solver.needsDrawActionPublic(history: history))
        history.append(.draw(1))

        // IP should draw next
        XCTAssertTrue(solver.needsDrawActionPublic(history: history))
        history.append(.draw(2))

        // Both players have drawn, should move to post-draw betting
        XCTAssertFalse(solver.needsDrawActionPublic(history: history))

        // Post-draw: OOP acts first with check or bet
        let postDrawActions = solver.getAvailableActionsPublic(history: history)
        XCTAssertTrue(postDrawActions.contains(.check), "OOP can check post-draw")
        XCTAssertTrue(postDrawActions.contains(.bet), "OOP can bet post-draw")
    }

    // MARK: - Post-Draw Action Tests

    func testPostDrawInitialActions() {
        // History: Pre-draw (call,check), both players drew, OOP acts first
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,  // Pre-draw betting
            .draw(1), .draw(1)  // Both draw 1
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertEqual(actions.count, 2, "OOP should have 2 options: check or bet")
        XCTAssertTrue(actions.contains(.check), "OOP can check")
        XCTAssertTrue(actions.contains(.bet), "OOP can bet")
    }

    func testPostDrawAfterCheck() {
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(1),
            .check  // OOP checks
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertTrue(actions.contains(.check), "IP can check back")
        XCTAssertTrue(actions.contains(.bet), "IP can bet")
    }

    func testPostDrawAfterBet() {
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(1),
            .bet  // OOP bets
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertTrue(actions.contains(.fold), "IP can fold")
        XCTAssertTrue(actions.contains(.call), "IP can call")
        XCTAssertTrue(actions.contains(.raise), "IP can raise")
    }

    // MARK: - Pot Calculation Tests

    func testPreDrawPotIncrease_Call() {
        let history: [DrawPokerCFRSolver.InfoSet.Action] = []
        let pot: Float = 1.5  // Initial pot (SB + BB)

        // SB calls (adding 0.5BB to reach 1BB total)
        let increase = solver.getPotIncreasePublic(action: .call, pot: pot, history: history)

        XCTAssertEqual(increase, 0.5, accuracy: 0.01, "SB calling should add 0.5BB")
    }

    func testPreDrawPotIncrease_Raise() {
        let history: [DrawPokerCFRSolver.InfoSet.Action] = []
        let pot: Float = 1.5

        // SB raises (typically 2BB total = 1.5BB more than SB's initial 0.5BB)
        let increase = solver.getPotIncreasePublic(action: .raise, pot: pot, history: history)

        // preDrawRaiseSize = 2.0, so raise adds 2BB
        XCTAssertEqual(increase, 2.0, accuracy: 0.01, "Pre-draw raise should add 2BB")
    }

    func testPostDrawPotIncrease_Bet() {
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(1)
        ]
        let pot: Float = 2.0  // Pot after pre-draw

        // Post-draw bet is pot-relative (0.5x pot by default)
        let increase = solver.getPotIncreasePublic(action: .bet, pot: pot, history: history)

        XCTAssertEqual(increase, 1.0, accuracy: 0.01, "Post-draw bet should be 0.5x pot = 1.0")
    }

    func testPostDrawPotIncrease_Raise() {
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(1)
        ]
        let pot: Float = 2.0

        // Post-draw raise is pot-relative (1.0x pot by default)
        let increase = solver.getPotIncreasePublic(action: .raise, pot: pot, history: history)

        XCTAssertEqual(increase, 2.0, accuracy: 0.01, "Post-draw raise should be 1.0x pot = 2.0")
    }

    // MARK: - Round Determination Tests

    func testRoundDetermination_PreDraw() {
        let history1: [DrawPokerCFRSolver.InfoSet.Action] = []
        XCTAssertEqual(solver.determineRoundPublic(history: history1), 1, "Empty history is round 1 (pre-draw)")

        let history2: [DrawPokerCFRSolver.InfoSet.Action] = [.call, .check]
        XCTAssertEqual(solver.determineRoundPublic(history: history2), 1, "Pre-draw betting is round 1")
    }

    func testRoundDetermination_PostDraw() {
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(1)
        ]
        XCTAssertEqual(solver.determineRoundPublic(history: history), 2, "After draws is round 2 (post-draw)")
    }

    // MARK: - Raise Counting Tests

    func testCountRaisesInCurrentRound_PreDraw() {
        var history: [DrawPokerCFRSolver.InfoSet.Action] = [.raise]
        XCTAssertEqual(solver.countRaisesInCurrentRoundPublic(history: history), 1)

        history.append(.raise)
        XCTAssertEqual(solver.countRaisesInCurrentRoundPublic(history: history), 2)

        history.append(.raise)
        XCTAssertEqual(solver.countRaisesInCurrentRoundPublic(history: history), 3)
    }

    func testCountRaisesInCurrentRound_PostDraw() {
        // Pre-draw raises shouldn't count in post-draw round
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .raise, .raise, .call,  // Pre-draw: 2 raises
            .draw(1), .draw(1),     // Draw phase
            .bet, .raise            // Post-draw: 1 raise
        ]

        // Should only count the post-draw raise
        XCTAssertEqual(solver.countRaisesInCurrentRoundPublic(history: history), 1,
                      "Should only count raises after draw actions")
    }

    // MARK: - Terminal State Tests

    func testTerminalState_Fold() {
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [.raise, .fold]
        XCTAssertTrue(solver.isTerminalPublic(history: history), "Fold creates terminal state")
    }

    func testTerminalState_ShowdownAfterCheckCheck() {
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,          // Pre-draw
            .draw(1), .draw(1),     // Draw
            .check, .check          // Post-draw check-check
        ]
        XCTAssertTrue(solver.isTerminalPublic(history: history),
                     "Check-check post-draw leads to showdown (terminal)")
    }

    func testTerminalState_ShowdownAfterBetCall() {
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(1),
            .bet, .call  // Bet-call leads to showdown
        ]
        XCTAssertTrue(solver.isTerminalPublic(history: history),
                     "Bet-call post-draw leads to showdown (terminal)")
    }

    // MARK: - Edge Cases

    func testEmptyHistoryIsNotTerminal() {
        let history: [DrawPokerCFRSolver.InfoSet.Action] = []
        XCTAssertFalse(solver.isTerminalPublic(history: history), "Empty history is not terminal")
    }

    func testDrawWithoutBettingCompletion() {
        // Should not allow draw actions if pre-draw betting isn't complete
        let history1: [DrawPokerCFRSolver.InfoSet.Action] = [.raise]
        XCTAssertFalse(solver.needsDrawActionPublic(history: history1),
                      "Cannot draw while pre-draw betting is ongoing")

        let history2: [DrawPokerCFRSolver.InfoSet.Action] = [.call]
        XCTAssertFalse(solver.needsDrawActionPublic(history: history2),
                      "Cannot draw until BB acts after SB calls")
    }

    func testComplexActionSequence() {
        // Test a realistic complex hand
        var history: [DrawPokerCFRSolver.InfoSet.Action] = []

        // Pre-draw: SB raises
        history.append(.raise)
        var actions = solver.getAvailableActionsPublic(history: history)
        XCTAssertTrue(actions.contains(.fold))
        XCTAssertTrue(actions.contains(.call))
        XCTAssertTrue(actions.contains(.raise))

        // BB 3-bets
        history.append(.raise)
        actions = solver.getAvailableActionsPublic(history: history)
        XCTAssertTrue(actions.contains(.raise), "SB can 4-bet")

        // SB calls
        history.append(.call)
        XCTAssertTrue(solver.isPreDrawBettingCompletePublic(history: history))

        // Draw phase
        history.append(.draw(1))  // OOP draws 1
        history.append(.draw(0))  // IP pats (stands pat)

        // Post-draw: OOP checks
        history.append(.check)
        actions = solver.getAvailableActionsPublic(history: history)
        XCTAssertTrue(actions.contains(.check), "IP can check back")
        XCTAssertTrue(actions.contains(.bet), "IP can bet")

        // IP bets
        history.append(.bet)
        actions = solver.getAvailableActionsPublic(history: history)
        XCTAssertTrue(actions.contains(.fold))
        XCTAssertTrue(actions.contains(.call))
        XCTAssertTrue(actions.contains(.raise))
    }
}

// MARK: - Test Helper Extensions

extension DrawPokerCFRSolver {
    /// Expose private methods for testing
    func getAvailableActionsPublic(history: [InfoSet.Action]) -> [InfoSet.Action] {
        return self.getAvailableActions(history: history)
    }

    func isPreDrawBettingCompletePublic(history: [InfoSet.Action]) -> Bool {
        return self.isPreDrawBettingComplete(history: history)
    }

    func needsDrawActionPublic(history: [InfoSet.Action]) -> Bool {
        return self.needsDrawAction(history: history)
    }

    func getPotIncreasePublic(action: InfoSet.Action, pot: Float, history: [InfoSet.Action]) -> Float {
        return self.getPotIncrease(action: action, pot: pot, history: history)
    }

    func determineRoundPublic(history: [InfoSet.Action]) -> Int {
        return self.determineRound(history: history)
    }

    func countRaisesInCurrentRoundPublic(history: [InfoSet.Action]) -> Int {
        return self.countRaisesInCurrentRound(history: history)
    }

    func isTerminalPublic(history: [InfoSet.Action]) -> Bool {
        return self.isTerminal(history: history)
    }

    /// Expose private nested types for testing
    typealias InfoSet = DrawPokerCFRSolver.InfoSet
}
