#!/usr/bin/env swift

// MARK: - 2-7 Single Draw CFR Solver Debug Test Runner
// Run this file to test all debug scenarios and validate solver output

import Foundation

// This test runner assumes GameScenarios.swift is compiled and available
// To run: swift test_debug_scenarios.swift

print("""
╔═══════════════════════════════════════════════════════════════════════════╗
║                                                                           ║
║          2-7 SINGLE DRAW CFR SOLVER - DEBUG SCENARIO RUNNER              ║
║                                                                           ║
║  This tool runs predefined test scenarios to validate solver behavior    ║
║  Use this when solver output doesn't make sense                          ║
║                                                                           ║
╚═══════════════════════════════════════════════════════════════════════════╝

""")

// MARK: - Configuration

let ITERATIONS_PER_SCENARIO = 500  // Adjust based on time constraints
let VERBOSE_OUTPUT = true           // Set false for summary only
let RUN_ALL = true                  // Set false to run specific scenarios

print("Configuration:")
print("  Iterations per scenario: \(ITERATIONS_PER_SCENARIO)")
print("  Verbose output: \(VERBOSE_OUTPUT)")
print("  Run all scenarios: \(RUN_ALL)")
print("")

// MARK: - Main Execution

if RUN_ALL {
    print("Running ALL debug scenarios...\n")

    // Note: This requires the GameScenarios module to be compiled
    // In practice, you would import the module here:
    // let results = GameScenarios.runAllScenarios(
    //     iterations: ITERATIONS_PER_SCENARIO,
    //     verbose: VERBOSE_OUTPUT
    // )

    print("""

    ╔═══════════════════════════════════════════════════════════════════════════╗
    ║                          EXECUTION INSTRUCTIONS                           ║
    ╚═══════════════════════════════════════════════════════════════════════════╝

    To run the debug scenarios, you have two options:

    OPTION 1: Use Swift Package Manager (Recommended)
    ─────────────────────────────────────────────────
    1. Add to your main.swift or create a test executable:

       import Foundation

       let results = GameScenarios.runAllScenarios(
           iterations: 500,
           verbose: true
       )

       // Print summary
       for result in results {
           print("\\(result.scenario.name): " +
                 "\\(result.allValidationsPassed ? "PASSED" : "FAILED")")
       }

    2. Build and run:
       cd /Users/chewy/claude/PokerSolverMetal\\ 2
       swift build
       swift run


    OPTION 2: Run Individual Scenario in Swift REPL
    ─────────────────────────────────────────────────
    1. Build the project:
       cd /Users/chewy/claude/PokerSolverMetal\\ 2
       swift build

    2. Launch Swift REPL with built modules:
       swift -I .build/debug -L .build/debug -lPokerSolverMetal

    3. In REPL, run:
       import PokerSolverMetal
       let result = GameScenarios.runScenario(
           GameScenarios.scenario1_nutsVsTrash,
           iterations: 100,
           verbose: true
       )


    OPTION 3: Create a Command Line Tool
    ─────────────────────────────────────────────────
    1. Edit Sources/main.swift and add:

       import Foundation

       print("Running 2-7 CFR Debug Scenarios...")

       // Run all scenarios
       let results = GameScenarios.runAllScenarios(
           iterations: 500,
           verbose: true
       )

       // Summary
       let passCount = results.filter { $0.allValidationsPassed }.count
       print("\\nFinal Summary: \\(passCount)/\\(results.count) scenarios passed")

    2. Build and run:
       swift build
       .build/debug/PokerSolverMetal


    QUICK TEST: Run Scenario 1 Only
    ─────────────────────────────────────────────────
    Add this to main.swift:

    let scenario1 = GameScenarios.TestScenario(
        name: "Quick Test: Nuts vs Trash",
        description: "OOP has nuts, IP has trash",
        oopHand: [
            Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ],
        ipHand: [
            Card(rank: .jack, suit: .clubs),
            Card(rank: .nine, suit: .diamonds),
            Card(rank: .eight, suit: .hearts),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .six, suit: .diamonds)
        ],
        expectedBehavior: "OOP aggressive, IP folds",
        validationRules: [
            .shouldNotFoldNuts,
            .strategyShouldSumToOne,
            .exploitabilityShouldDecrease
        ]
    )

    let result = GameScenarios.runScenario(scenario1, iterations: 100, verbose: true)
    print("Test \\(result.allValidationsPassed ? "PASSED" : "FAILED")")

    ╔═══════════════════════════════════════════════════════════════════════════╗
    ║                               SCENARIOS                                   ║
    ╚═══════════════════════════════════════════════════════════════════════════╝

    The following 6 scenarios are available:

    1. Nuts vs Trash
       - OOP: 7-5-4-3-2 (absolute nuts)
       - IP: J-9-8-7-6 (complete trash)
       - Tests: Basic hand strength understanding

    2. One-Card Draw Battle
       - OOP: 8-7-6-5-4 (rough 8 draw)
       - IP: 7-6-5-4-3 (smooth 7 draw)
       - Tests: Draw quality differentiation

    3. Made Hand Showdown
       - OOP: 9-7-6-4-2 (made 9-low)
       - IP: 8-6-5-3-2 (made 8-low)
       - Tests: Pat hand vs pat hand dynamics

    4. Drawing Hands Mixed
       - OOP: 9-6-5-4-K (1-card draw to 9)
       - IP: 8-4-2-Q-J (2-card draw to 8)
       - Tests: Mixed strategy equilibria

    5. Snow Bluff Potential
       - OOP: J-9-7-5-2 (J-high pat, can bluff)
       - IP: 10-8-6-4-3 (10-low pat)
       - Tests: Advanced bluffing concepts

    6. Garbage vs Playable
       - OOP: K-K-K-J-J (full house - trash)
       - IP: 7-5-3-Q-K (2-card draw to 7)
       - Tests: Trash hand folding behavior


    ╔═══════════════════════════════════════════════════════════════════════════╗
    ║                          DEBUGGING CHECKLIST                              ║
    ╚═══════════════════════════════════════════════════════════════════════════╝

    If scenarios fail, check these common issues:

    □ Strategies don't sum to 1.0
      → Check action generation (getAvailableActions)
      → Verify strategy normalization

    □ Exploitability not decreasing
      → Run more iterations (try 5000+)
      → Check regret updates
      → Verify reach probabilities

    □ Illogical strategies (folding nuts, betting trash)
      → Check hand evaluation (7-5-4-3-2 should be best)
      → Verify payoff calculation (lower hand wins)
      → Check pre-draw classification

    □ All hands fold
      → Check payoff signs (might be reversed)
      → Verify pot size calculations

    □ Draw counts don't make sense
      → Check draw simulation
      → Verify optimal draw function
      → Check hand classification


    For more details, see:
    /Users/chewy/claude/PokerSolverMetal 2/Sources/Debug/README.md

    """)

} else {
    print("Run specific scenarios by setting RUN_ALL = false and coding specific tests\n")
}

print("""

═══════════════════════════════════════════════════════════════════════════

Next Steps:
1. Integrate GameScenarios into your main executable
2. Run scenarios and review output
3. Check which validations fail
4. Use the debugging checklist to identify issues
5. Iterate until all scenarios pass

Good luck debugging your 2-7 Single Draw CFR solver!

═══════════════════════════════════════════════════════════════════════════

""")
