import Foundation

// MARK: - Scenario Test Runner
// Command-line runner for GameScenarios debugging tests

@available(macOS 13.0, *)
public struct ScenarioRunner {

    public static func runAllScenarios(iterations: Int = 1000, verbose: Bool = true) {
        print("""
        ╔═══════════════════════════════════════════════════════════════╗
        ║  2-7 Single Draw CFR - Scenario Debugging Suite              ║
        ╚═══════════════════════════════════════════════════════════════╝

        Running \(GameScenarios.allScenarios.count) test scenarios with \(iterations) iterations each...

        """)

        var passed = 0
        var failed = 0
        var warnings = 0

        for (index, scenario) in GameScenarios.allScenarios.enumerated() {
            print("[\(index + 1)/\(GameScenarios.allScenarios.count)] \(scenario.name)")
            print(String(repeating: "─", count: 70))

            let result = GameScenarios.runScenario(
                scenario,
                iterations: iterations,
                verbose: verbose
            )

            print(result.summary)

            if result.allValidationsPassed {
                passed += 1
                print("✅ PASSED\n")
            } else if result.hasErrors {
                failed += 1
                print("❌ FAILED\n")
            } else {
                warnings += 1
                print("⚠️  WARNING\n")
            }
        }

        print("""

        ╔═══════════════════════════════════════════════════════════════╗
        ║  Final Results                                                ║
        ╚═══════════════════════════════════════════════════════════════╝

        Total Scenarios: \(GameScenarios.allScenarios.count)
        ✅ Passed:       \(passed)
        ⚠️  Warnings:     \(warnings)
        ❌ Failed:       \(failed)

        """)

        if failed == 0 {
            print("🎉 All scenarios passed! Your CFR solver is working correctly.\n")
        } else {
            print("⚠️  Some scenarios failed. Review the output above to debug issues.\n")
        }
    }

    public static func runSingleScenario(
        _ scenarioIndex: Int,
        iterations: Int = 1000,
        verbose: Bool = true
    ) {
        guard scenarioIndex > 0 && scenarioIndex <= GameScenarios.allScenarios.count else {
            print("❌ Invalid scenario index. Must be between 1 and \(GameScenarios.allScenarios.count)")
            return
        }

        let scenario = GameScenarios.allScenarios[scenarioIndex - 1]

        print("""
        ╔═══════════════════════════════════════════════════════════════╗
        ║  Running Single Scenario                                      ║
        ╚═══════════════════════════════════════════════════════════════╝

        \(scenario.name)

        """)

        let result = GameScenarios.runScenario(
            scenario,
            iterations: iterations,
            verbose: verbose
        )

        print(result.summary)

        if result.allValidationsPassed {
            print("\n✅ Scenario PASSED")
        } else if result.hasErrors {
            print("\n❌ Scenario FAILED")
        } else {
            print("\n⚠️  Scenario completed with WARNINGS")
        }
    }

    public static func listScenarios() {
        print("""
        ╔═══════════════════════════════════════════════════════════════╗
        ║  Available Test Scenarios                                     ║
        ╚═══════════════════════════════════════════════════════════════╝

        """)

        for (index, scenario) in GameScenarios.allScenarios.enumerated() {
            print("[\(index + 1)] \(scenario.name)")
            print("    \(scenario.description.components(separatedBy: "\n").first ?? "")")
            print()
        }

        print("""
        Usage:
          poker-solver --test-scenarios              # Run all scenarios
          poker-solver --test-scenarios <number>     # Run specific scenario
          poker-solver --test-scenarios --list       # Show this list

        """)
    }

    public static func runQuickTest() {
        print("""
        ╔═══════════════════════════════════════════════════════════════╗
        ║  Quick Sanity Check (100 iterations each)                     ║
        ╚═══════════════════════════════════════════════════════════════╝

        """)

        // Run first 3 scenarios with reduced iterations for quick testing
        for i in 0..<min(3, GameScenarios.allScenarios.count) {
            let scenario = GameScenarios.allScenarios[i]
            print("[\(i + 1)] \(scenario.name)... ", terminator: "")

            let result = GameScenarios.runScenario(
                scenario,
                iterations: 100,
                verbose: false
            )

            if result.allValidationsPassed {
                print("✅ PASSED")
            } else if result.hasErrors {
                print("❌ FAILED")
                print("   \(result.summary.components(separatedBy: "\n").first ?? "")")
            } else {
                print("⚠️  WARNING")
            }
        }

        print("\nQuick test complete!\n")
    }
}
