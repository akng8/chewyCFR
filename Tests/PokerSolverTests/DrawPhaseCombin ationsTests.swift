import XCTest
@testable import PokerSolverMetal

/// Comprehensive tests for all draw phase combinations in 2-7 Single Draw
/// Tests all combinations of draw counts (0, 1, 2, 3) for both OOP and IP positions
final class DrawPhaseCombinationsTests: XCTestCase {

    var solver: DrawPokerCFRSolver!

    override func setUp() {
        super.setUp()
        solver = DrawPokerCFRSolver(
            smallBlind: 0.5,
            bigBlind: 1.0,
            ante: 0.0,
            effectiveStack: 100.0,
            preDrawRaiseSize: 2.0,
            postDrawBetSizes: [0.5, 1.0],
            maxRaises: 4,
            useGPU: false
        )
    }

    // MARK: - OOP Draws 0 (Stand Pat)

    func testOOPDraw0_IPDraw0() {
        // Both players stand pat
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,       // Pre-draw: check-check
            .draw(0), .draw(0)   // Both stand pat
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        // Should be post-draw betting: OOP acts first
        XCTAssertTrue(actions.contains(.check), "OOP can check post-draw")
        XCTAssertTrue(actions.contains(.bet), "OOP can bet post-draw")
        XCTAssertEqual(actions.count, 2, "OOP should have check/bet options")

        // Verify we're in round 2 (post-draw)
        XCTAssertEqual(solver.determineRoundPublic(history: history), 2)
    }

    func testOOPDraw0_IPDraw1() {
        // OOP stands pat, IP draws 1
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(0), .draw(1)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
        XCTAssertFalse(solver.isTerminalPublic(history: history))
    }

    func testOOPDraw0_IPDraw2() {
        // OOP stands pat, IP draws 2
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(0), .draw(2)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertEqual(actions.count, 2)
        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
    }

    func testOOPDraw0_IPDraw3() {
        // OOP stands pat, IP draws 3
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(0), .draw(3)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
        XCTAssertEqual(solver.determineRoundPublic(history: history), 2)
    }

    // MARK: - OOP Draws 1

    func testOOPDraw1_IPDraw0() {
        // OOP draws 1, IP stands pat
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(0)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
        XCTAssertEqual(actions.count, 2)
    }

    func testOOPDraw1_IPDraw1() {
        // Both draw 1 card
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(1)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
        XCTAssertFalse(solver.isTerminalPublic(history: history))
    }

    func testOOPDraw1_IPDraw2() {
        // OOP draws 1, IP draws 2
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(2)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertEqual(actions.count, 2)
        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
    }

    func testOOPDraw1_IPDraw3() {
        // OOP draws 1, IP draws 3
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(3)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
    }

    // MARK: - OOP Draws 2

    func testOOPDraw2_IPDraw0() {
        // OOP draws 2, IP stands pat
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(2), .draw(0)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
        XCTAssertEqual(actions.count, 2)
    }

    func testOOPDraw2_IPDraw1() {
        // OOP draws 2, IP draws 1
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(2), .draw(1)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
    }

    func testOOPDraw2_IPDraw2() {
        // Both draw 2 cards
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(2), .draw(2)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertEqual(actions.count, 2)
        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
    }

    func testOOPDraw2_IPDraw3() {
        // OOP draws 2, IP draws 3
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(2), .draw(3)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
    }

    // MARK: - OOP Draws 3

    func testOOPDraw3_IPDraw0() {
        // OOP draws 3, IP stands pat
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(3), .draw(0)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
        XCTAssertEqual(actions.count, 2)
    }

    func testOOPDraw3_IPDraw1() {
        // OOP draws 3, IP draws 1
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(3), .draw(1)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
    }

    func testOOPDraw3_IPDraw2() {
        // OOP draws 3, IP draws 2
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(3), .draw(2)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertEqual(actions.count, 2)
        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
    }

    func testOOPDraw3_IPDraw3() {
        // Both draw 3 cards (maximum)
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(3), .draw(3)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
        XCTAssertEqual(solver.determineRoundPublic(history: history), 2)
    }

    // MARK: - Post-Draw Betting After Various Draw Combinations

    func testPostDrawBetting_PatVsDraw() {
        // OOP stands pat, IP draws 1, then OOP bets
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(0), .draw(1),
            .bet  // OOP bets
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        // IP should be able to fold, call, or raise
        XCTAssertTrue(actions.contains(.fold))
        XCTAssertTrue(actions.contains(.call))
        XCTAssertTrue(actions.contains(.raise))
    }

    func testPostDrawBetting_BothDraw1() {
        // Both draw 1, OOP checks, IP bets
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(1),
            .check, .bet  // OOP checks, IP bets
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        // OOP should be able to fold, call, or raise
        XCTAssertTrue(actions.contains(.fold))
        XCTAssertTrue(actions.contains(.call))
        XCTAssertTrue(actions.contains(.raise))
    }

    func testPostDrawBetting_Draw3VsPat() {
        // OOP draws 3, IP stands pat, OOP checks
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(3), .draw(0),
            .check  // OOP checks
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        // IP should be able to check back or bet
        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
    }

    // MARK: - Showdown Scenarios After Different Draws

    func testShowdown_CheckCheckAfterPatVsPat() {
        // Both stand pat, check-check goes to showdown
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(0), .draw(0),
            .check, .check  // Check-check
        ]

        XCTAssertTrue(solver.isTerminalPublic(history: history),
                     "Check-check post-draw should be terminal")
    }

    func testShowdown_BetCallAfterDraw1VsDraw2() {
        // OOP draws 1, IP draws 2, OOP bets, IP calls
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(2),
            .bet, .call  // Bet-call
        ]

        XCTAssertTrue(solver.isTerminalPublic(history: history),
                     "Bet-call post-draw should be terminal")
    }

    func testShowdown_RaiseCallAfterDraw3VsPat() {
        // OOP draws 3, IP pats, OOP checks, IP bets, OOP raises, IP calls
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(3), .draw(0),
            .check, .bet, .raise, .call
        ]

        XCTAssertTrue(solver.isTerminalPublic(history: history),
                     "Final call should be terminal")
    }

    // MARK: - Fold Scenarios After Different Draws

    func testFold_AfterPatVsDraw3() {
        // OOP pats, IP draws 3, OOP bets, IP folds
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(0), .draw(3),
            .bet, .fold
        ]

        XCTAssertTrue(solver.isTerminalPublic(history: history),
                     "Fold should create terminal state")
    }

    func testFold_AfterDraw2VsDraw2() {
        // Both draw 2, OOP checks, IP bets, OOP folds
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(2), .draw(2),
            .check, .bet, .fold
        ]

        XCTAssertTrue(solver.isTerminalPublic(history: history))
    }

    // MARK: - Draw Count Validation

    func testAllDrawCountsValid() {
        // Verify all draw counts 0-3 are valid after pre-draw betting
        let baseHistory: [DrawPokerCFRSolver.InfoSet.Action] = [.call, .check]

        for drawCount in 0...3 {
            let history = baseHistory + [.draw(drawCount)]
            let actions = solver.getAvailableActionsPublic(history: history)

            // After OOP draws, IP should have draw options
            XCTAssertTrue(actions.contains(.draw(0)), "IP can draw 0 (pat)")
            XCTAssertTrue(actions.contains(.draw(1)), "IP can draw 1")
            XCTAssertTrue(actions.contains(.draw(2)), "IP can draw 2")
            XCTAssertTrue(actions.contains(.draw(3)), "IP can draw 3")
        }
    }

    func testDrawCountOrderMatters() {
        // OOP must draw before IP
        let history1: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1)  // OOP draws first
        ]

        let actions1 = solver.getAvailableActionsPublic(history: history1)
        XCTAssertTrue(actions1.contains(.draw(0)), "IP should draw after OOP")

        let history2: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(2)  // Both have drawn
        ]

        let actions2 = solver.getAvailableActionsPublic(history: history2)
        XCTAssertFalse(actions2.contains(.draw(0)), "No more draws after both players drew")
        XCTAssertTrue(actions2.contains(.check) || actions2.contains(.bet),
                     "Should move to post-draw betting")
    }

    // MARK: - Complex Multi-Round Scenarios

    func testComplexScenario_RaisePreDraw_Draw1vs0_RaisePostDraw() {
        // Pre-draw: SB raises, BB 3-bets, SB calls
        // Draw: OOP draws 1, IP stands pat
        // Post-draw: OOP checks, IP bets, OOP raises
        var history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .raise, .raise, .call  // Pre-draw 3-bet, call
        ]

        // Pre-draw should be complete
        XCTAssertTrue(solver.isPreDrawBettingCompletePublic(history: history))

        // Draw phase
        history.append(.draw(1))  // OOP draws 1
        history.append(.draw(0))  // IP stands pat

        // Post-draw betting
        history.append(.check)    // OOP checks
        history.append(.bet)      // IP bets
        history.append(.raise)    // OOP raises

        let actions = solver.getAvailableActionsPublic(history: history)

        // IP facing raise can fold, call, or re-raise
        XCTAssertTrue(actions.contains(.fold))
        XCTAssertTrue(actions.contains(.call))
        XCTAssertTrue(actions.contains(.raise))
    }

    func testComplexScenario_CheckCheck_Draw2vs3_CheckFold() {
        // Pre-draw: check-check
        // Draw: OOP draws 2, IP draws 3
        // Post-draw: OOP bets, IP folds
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,         // Pre-draw
            .draw(2), .draw(3),    // Draw phase
            .bet, .fold            // Post-draw
        ]

        XCTAssertTrue(solver.isTerminalPublic(history: history))
        XCTAssertEqual(solver.determineRoundPublic(history: history), 2)
    }

    // MARK: - Strategic Draw Combinations

    func testStrategicDraws_SnowVsOneCard() {
        // "Snow" scenario: IP stands pat (bluff), OOP draws 1
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(0)  // OOP draws, IP pats (potential snow)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        // OOP acts first post-draw
        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
    }

    func testStrategicDraws_BothDrawMax() {
        // Both players draw maximum (3 cards) - weak hands
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(3), .draw(3)
        ]

        let actions = solver.getAvailableActionsPublic(history: history)

        // Should still have normal post-draw options
        XCTAssertTrue(actions.contains(.check))
        XCTAssertTrue(actions.contains(.bet))
        XCTAssertFalse(solver.isTerminalPublic(history: history))
    }

    // MARK: - Edge Cases

    func testEdgeCase_AllActionsAvailableAfterEachDrawCombo() {
        // Test that all 16 draw combinations (4x4) lead to valid post-draw states
        var validCombos = 0

        for oopDraw in 0...3 {
            for ipDraw in 0...3 {
                let history: [DrawPokerCFRSolver.InfoSet.Action] = [
                    .call, .check,
                    .draw(oopDraw), .draw(ipDraw)
                ]

                let actions = solver.getAvailableActionsPublic(history: history)

                // All combos should lead to post-draw betting
                if actions.contains(.check) && actions.contains(.bet) {
                    validCombos += 1
                }
            }
        }

        XCTAssertEqual(validCombos, 16, "All 16 draw combinations should be valid")
    }

    func testEdgeCase_NoDrawsAllowedDuringBetting() {
        // Draw actions should only be available after pre-draw betting completes
        let histories: [[DrawPokerCFRSolver.InfoSet.Action]] = [
            [],                    // Initial state
            [.raise],              // After raise
            [.call],               // After call
            [.raise, .raise],      // After re-raise
        ]

        for history in histories {
            let actions = solver.getAvailableActionsPublic(history: history)

            // Should not have draw actions during pre-draw betting
            XCTAssertFalse(actions.contains(.draw(0)), "No draws during betting")
            XCTAssertFalse(actions.contains(.draw(1)), "No draws during betting")
            XCTAssertFalse(actions.contains(.draw(2)), "No draws during betting")
            XCTAssertFalse(actions.contains(.draw(3)), "No draws during betting")
        }
    }

    func testEdgeCase_ExactlyTwoDraws Required() {
        // After one draw, should need exactly one more draw before post-draw betting
        let history: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1)  // OOP drew
        ]

        // Should still need draw action
        XCTAssertTrue(solver.needsDrawActionPublic(history: history))

        let historyAfterBothDraw: [DrawPokerCFRSolver.InfoSet.Action] = [
            .call, .check,
            .draw(1), .draw(2)  // Both drew
        ]

        // Should not need draw action anymore
        XCTAssertFalse(solver.needsDrawActionPublic(history: historyAfterBothDraw))
    }

    // MARK: - Round Determination

    func testRoundDetermination_AllDrawCombos() {
        for oopDraw in 0...3 {
            for ipDraw in 0...3 {
                let history: [DrawPokerCFRSolver.InfoSet.Action] = [
                    .call, .check,
                    .draw(oopDraw), .draw(ipDraw)
                ]

                XCTAssertEqual(solver.determineRoundPublic(history: history), 2,
                              "After draws (\(oopDraw), \(ipDraw)), should be round 2")
            }
        }
    }
}

// MARK: - Helper Extension (matching DrawPokerActionTests)

extension DrawPokerCFRSolver {
    func getAvailableActionsPublic(history: [InfoSet.Action]) -> [InfoSet.Action] {
        return self.getAvailableActions(history: history)
    }

    func isPreDrawBettingCompletePublic(history: [InfoSet.Action]) -> Bool {
        return self.isPreDrawBettingComplete(history: history)
    }

    func needsDrawActionPublic(history: [InfoSet.Action]) -> Bool {
        return self.needsDrawAction(history: history)
    }

    func determineRoundPublic(history: [InfoSet.Action]) -> Int {
        return self.determineRound(history: history)
    }

    func isTerminalPublic(history: [InfoSet.Action]) -> Bool {
        return self.isTerminal(history: history)
    }
}
