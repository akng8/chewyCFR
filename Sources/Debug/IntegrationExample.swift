import Foundation

// MARK: - Integration Example for Debug Scenarios
// Copy this code into your main.swift or create a separate executable

/*

// EXAMPLE 1: Run a single scenario with detailed output
func testSingleScenario() {
    print("Testing Scenario 1: Nuts vs Trash\n")

    let result = GameScenarios.runScenario(
        GameScenarios.scenario1_nutsVsTrash,
        iterations: 1000,
        verbose: true
    )

    // Check results
    if result.allValidationsPassed {
        print("\n✓ SUCCESS: All validations passed!")
    } else {
        print("\n✗ FAILURE: Some validations failed")
        print("\nFailed validations:")
        for validation in result.validationResults where !validation.passed {
            print("  - \(validation.message)")
        }
    }

    // Print exploitability convergence
    print("\nExploitability over time:")
    for (i, expl) in result.exploitabilityHistory.enumerated() {
        print("  After \(i * 100) iterations: \(String(format: "%.6f", expl)) BB/hand")
    }
}

// EXAMPLE 2: Run all scenarios and generate report
func testAllScenarios() {
    print("Running all debug scenarios...\n")

    let results = GameScenarios.runAllScenarios(
        iterations: 500,
        verbose: false  // Less verbose for batch testing
    )

    // Generate report
    print("\n" + String(repeating: "=", count: 80))
    print("FULL SCENARIO TEST REPORT")
    print(String(repeating: "=", count: 80))

    var totalPassed = 0
    var totalFailed = 0

    for (index, result) in results.enumerated() {
        let statusIcon = result.allValidationsPassed ? "✓" : "✗"
        let statusText = result.allValidationsPassed ? "PASSED" : "FAILED"

        print("\n[\(index + 1)] \(result.scenario.name): \(statusIcon) \(statusText)")
        print("     Final Exploitability: \(String(format: "%.6f", result.finalExploitability))")
        print("     Validations: \(result.validationResults.filter { $0.passed }.count)/\(result.validationResults.count) passed")

        if !result.allValidationsPassed {
            print("     Failed checks:")
            for validation in result.validationResults where !validation.passed {
                print("       - \(validation.message)")
            }
            totalFailed += 1
        } else {
            totalPassed += 1
        }
    }

    print("\n" + String(repeating: "=", count: 80))
    print("SUMMARY: \(totalPassed) passed, \(totalFailed) failed out of \(results.count) total")
    print(String(repeating: "=", count: 80))
}

// EXAMPLE 3: Create and test custom scenario
func testCustomScenario() {
    // Define a custom scenario
    let customScenario = GameScenarios.TestScenario(
        name: "Custom Test: Premium 8 vs Weak 9",
        description: "Testing premium 8-low vs marginal 9-low",
        oopHand: [
            Card(rank: .eight, suit: .spades),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)
        ],
        ipHand: [
            Card(rank: .nine, suit: .hearts),
            Card(rank: .eight, suit: .clubs),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .six, suit: .hearts),
            Card(rank: .five, suit: .spades)
        ],
        expectedBehavior: "OOP should bet for value, IP should be cautious",
        validationRules: [
            .oopShouldBetFrequency(min: 0.4, max: 0.8, description: "OOP should bet with premium 8"),
            .oopShouldDrawCards(count: 0, frequency: 0.85),
            .ipShouldDrawCards(count: 0, frequency: 0.75),
            .strategyShouldSumToOne,
            .exploitabilityShouldDecrease
        ]
    )

    print("Running custom scenario...\n")

    let result = GameScenarios.runScenario(
        customScenario,
        iterations: 1000,
        verbose: true
    )

    print("\nCustom scenario \(result.allValidationsPassed ? "PASSED" : "FAILED")")
}

// EXAMPLE 4: Quick sanity check
func quickSanityCheck() {
    print("Running quick sanity check (100 iterations)...\n")

    // Just test that solver can handle basic scenario
    let result = GameScenarios.runScenario(
        GameScenarios.scenario1_nutsVsTrash,
        iterations: 100,
        verbose: false
    )

    let strategiesValid = result.validationResults.first { validation in
        if case .strategyShouldSumToOne = validation.rule {
            return validation.passed
        }
        return false
    }

    if let valid = strategiesValid, valid.passed {
        print("✓ Sanity check PASSED - strategies sum to 1.0")
    } else {
        print("✗ Sanity check FAILED - strategies don't sum to 1.0")
        print("  This indicates a fundamental bug in action generation or strategy normalization")
    }
}

// EXAMPLE 5: Convergence analysis
func analyzeConvergence() {
    print("Analyzing CFR convergence...\n")

    let result = GameScenarios.runScenario(
        GameScenarios.scenario1_nutsVsTrash,
        iterations: 5000,
        verbose: false
    )

    print("Exploitability Convergence:")
    print(String(repeating: "-", count: 60))

    if result.exploitabilityHistory.count >= 2 {
        let first = result.exploitabilityHistory.first!
        let last = result.exploitabilityHistory.last!
        let improvement = ((first - last) / first) * 100

        print("Initial exploitability: \(String(format: "%.6f", first)) BB/hand")
        print("Final exploitability:   \(String(format: "%.6f", last)) BB/hand")
        print("Improvement:            \(String(format: "%.1f%%", improvement))")

        // Check if converging properly
        if improvement > 0 {
            print("\n✓ Solver is converging (exploitability decreasing)")
        } else if improvement < -10 {
            print("\n✗ WARNING: Exploitability increasing - possible bug!")
        } else {
            print("\n⚠ Exploitability flat - might need more iterations")
        }

        // Plot convergence
        print("\nConvergence plot:")
        for (i, expl) in result.exploitabilityHistory.enumerated() {
            let normalized = Int((expl / first) * 50)
            let bar = String(repeating: "█", count: max(0, min(50, normalized)))
            print("  \(String(format: "%5d", i * 100)): \(bar) \(String(format: "%.6f", expl))")
        }
    }
}

// EXAMPLE 6: Compare pre-draw and post-draw strategies
func compareStrategies() {
    print("Comparing pre-draw vs post-draw strategies...\n")

    let result = GameScenarios.runScenario(
        GameScenarios.scenario2_oneCardDraws,
        iterations: 2000,
        verbose: false
    )

    print("Strategy Evolution:")
    print(String(repeating: "-", count: 80))

    print("\nOOP (rough 8 one-card draw):")
    print("  Pre-draw:")
    for (action, freq) in result.analysis.oopPreDrawStrategy.sorted(by: { $0.key < $1.key }) {
        print("    \(action): \(String(format: "%5.1f%%", freq * 100))")
    }

    print("  Draw strategy:")
    for (count, freq) in result.analysis.oopDrawStrategy.sorted(by: { $0.key < $1.key }) {
        print("    Draw \(count): \(String(format: "%5.1f%%", freq * 100))")
    }

    print("  Post-draw:")
    for (action, freq) in result.analysis.oopPostDrawStrategy.sorted(by: { $0.key < $1.key }) {
        print("    \(action): \(String(format: "%5.1f%%", freq * 100))")
    }

    print("\nIP (smooth 7 one-card draw):")
    print("  Pre-draw:")
    for (action, freq) in result.analysis.ipPreDrawStrategy.sorted(by: { $0.key < $1.key }) {
        print("    \(action): \(String(format: "%5.1f%%", freq * 100))")
    }

    print("  Draw strategy:")
    for (count, freq) in result.analysis.ipDrawStrategy.sorted(by: { $0.key < $1.key }) {
        print("    Draw \(count): \(String(format: "%5.1f%%", freq * 100))")
    }

    print("  Post-draw:")
    for (action, freq) in result.analysis.ipPostDrawStrategy.sorted(by: { $0.key < $1.key }) {
        print("    \(action): \(String(format: "%5.1f%%", freq * 100))")
    }
}

// MAIN FUNCTION - Choose which example to run
func runDebugExamples() {
    print("""
    ╔═══════════════════════════════════════════════════════════════════════╗
    ║                 2-7 CFR SOLVER DEBUG EXAMPLES                        ║
    ╚═══════════════════════════════════════════════════════════════════════╝

    """)

    // Uncomment the example you want to run:

    // Example 1: Single scenario with full details
    testSingleScenario()

    // Example 2: All scenarios with summary report
    // testAllScenarios()

    // Example 3: Custom scenario
    // testCustomScenario()

    // Example 4: Quick sanity check
    // quickSanityCheck()

    // Example 5: Convergence analysis
    // analyzeConvergence()

    // Example 6: Strategy comparison
    // compareStrategies()
}

*/

// MARK: - Usage Instructions

/*

TO USE THESE EXAMPLES:

1. Copy the example function you want to use
2. Paste into your main.swift
3. Call the function from your main entry point
4. Build and run:
   cd /Users/chewy/claude/PokerSolverMetal\ 2
   swift build
   swift run

RECOMMENDED TESTING ORDER:

1. quickSanityCheck()     - 30 seconds  - Verify basic functionality
2. testSingleScenario()   - 2 minutes   - Deep dive on one scenario
3. analyzeConvergence()   - 5 minutes   - Check CFR convergence
4. testAllScenarios()     - 10 minutes  - Full validation suite
5. testCustomScenario()   - As needed   - Test specific situations
6. compareStrategies()    - 3 minutes   - Understand strategy evolution

*/
