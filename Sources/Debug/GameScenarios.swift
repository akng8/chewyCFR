import Foundation

// MARK: - 2-7 Single Draw CFR Debug Scenarios
// Comprehensive debugging tool with predefined test scenarios and validation

public struct GameScenarios {

    // MARK: - Test Scenario Definition

    public struct TestScenario {
        let name: String
        let description: String
        let oopHand: [Card]
        let ipHand: [Card]
        let expectedBehavior: String
        let validationRules: [ValidationRule]

        public enum ValidationRule {
            case oopShouldBetFrequency(min: Float, max: Float, description: String)
            case ipShouldFoldFrequency(min: Float, max: Float, description: String)
            case oopShouldDrawCards(count: Int, frequency: Float)
            case ipShouldDrawCards(count: Int, frequency: Float)
            case exploitabilityShouldDecrease
            case strategyShouldSumToOne
            case shouldNotFoldNuts
            case shouldNotBetWithTrash(threshold: Float)
        }
    }

    // MARK: - Predefined Scenarios

    public static var allScenarios: [TestScenario] {
        return [
            scenario1_nutsVsTrash,
            scenario2_oneCardDraws,
            scenario3_patVsPat,
            scenario4_drawingHands,
            scenario5_snowBluff,
            scenario6_mixedStrategies
        ]
    }

    // SCENARIO 1: Absolute Nuts vs Complete Trash
    static var scenario1_nutsVsTrash: TestScenario {
        return TestScenario(
        name: "Scenario 1: Nuts vs Trash",
        description: """
        OOP has 7-5-4-3-2 (the absolute nuts - best possible hand in 2-7)
        IP has J-9-8-7-6 (complete trash - terrible hand)

        EXPECTED BEHAVIOR:
        - OOP should bet/raise very aggressively pre-draw
        - OOP should stand pat (draw 0)
        - IP should fold almost always to any aggression
        - IP should draw heavily if they call (3 cards likely)
        - Post-draw: OOP should value bet big, IP should fold

        This tests if the solver understands absolute hand strength.
        """,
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
        expectedBehavior: "OOP aggressive betting, IP folding, OOP stands pat",
        validationRules: [
            .shouldNotFoldNuts,
            .oopShouldBetFrequency(min: 0.6, max: 1.0, description: "OOP should bet/raise 60%+ with the nuts"),
            .ipShouldFoldFrequency(min: 0.7, max: 1.0, description: "IP should fold 70%+ with trash"),
            .oopShouldDrawCards(count: 0, frequency: 0.95),
            .strategyShouldSumToOne,
            .exploitabilityShouldDecrease
        ])
    }

    // SCENARIO 2: One-Card Draw Battle
    static var scenario2_oneCardDraws: TestScenario {
        return TestScenario(
        name: "Scenario 2: One-Card Draw Battle",
        description: """
        OOP has 8-7-6-5-4 (rough 8 one-card draw - needs K, Q, J, or A to NOT pair)
        IP has 7-6-5-4-3 (smooth 7 one-card draw - makes 7-low with many cards)

        EXPECTED BEHAVIOR:
        - Both players should draw 1 card at high frequency (>90%)
        - Pre-draw: IP should be more aggressive (better draw)
        - Post-draw: IP should bet more often (likely to have made a better hand)
        - OOP should check/call more often post-draw
        - IP's draw is significantly stronger (can hit any non-pairing card except 7,6,5,4,3)

        This tests if the solver understands draw quality differences.
        """,
        oopHand: [
            Card(rank: .eight, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .six, suit: .clubs),
            Card(rank: .five, suit: .hearts),
            Card(rank: .four, suit: .spades)
        ],
        ipHand: [
            Card(rank: .seven, suit: .hearts),
            Card(rank: .six, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .spades)
        ],
        expectedBehavior: "Both draw 1, IP more aggressive post-draw",
        validationRules: [
            .oopShouldDrawCards(count: 1, frequency: 0.9),
            .ipShouldDrawCards(count: 1, frequency: 0.9),
            .strategyShouldSumToOne,
            .exploitabilityShouldDecrease
        ]
        )
    }

    // SCENARIO 3: Pat Hand Showdown
    static var scenario3_patVsPat: TestScenario {
        return TestScenario(
        name: "Scenario 3: Made Hand vs Better Made Hand",
        description: """
        OOP has 9-7-6-4-2 (made 9-low - marginal pat hand)
        IP has 8-6-5-3-2 (made 8-low - strong pat hand)

        EXPECTED BEHAVIOR:
        - Both should stand pat (draw 0) almost always
        - IP should bet for value post-draw (better hand)
        - OOP should mostly call with pot odds (trap potential, not crushed)
        - OOP might check/call strategy
        - IP should not check back too often (has clear value)

        This tests if the solver understands made hand vs made hand dynamics.
        """,
        oopHand: [
            Card(rank: .nine, suit: .spades),
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .six, suit: .clubs),
            Card(rank: .four, suit: .hearts),
            Card(rank: .two, suit: .diamonds)
        ],
        ipHand: [
            Card(rank: .eight, suit: .hearts),
            Card(rank: .six, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .three, suit: .clubs),
            Card(rank: .two, suit: .hearts)
        ],
        expectedBehavior: "Both stand pat, IP bets for value, OOP calls with pot odds",
        validationRules: [
            .oopShouldDrawCards(count: 0, frequency: 0.85),
            .ipShouldDrawCards(count: 0, frequency: 0.90),
            .strategyShouldSumToOne,
            .exploitabilityShouldDecrease
        ]
        )
    }

    // SCENARIO 4: Drawing Hands Mixed
    static var scenario4_drawingHands: TestScenario {
        return TestScenario(
        name: "Scenario 4: Drawing Hands with Mixed Strategies",
        description: """
        OOP has 9-6-5-4-K (one-card draw to smooth 9)
        IP has 8-4-2-Q-J (two-card draw to strong 8)

        EXPECTED BEHAVIOR:
        - OOP should draw 1 card almost always
        - IP should draw 2 cards almost always
        - Pre-draw: Mixed checking and betting (both have playable draws)
        - IP's 2-card draw is weaker, so should be more cautious
        - OOP has better immediate equity (one card away)

        This tests mixed strategy understanding.
        """,
        oopHand: [
            Card(rank: .nine, suit: .clubs),
            Card(rank: .six, suit: .diamonds),
            Card(rank: .five, suit: .hearts),
            Card(rank: .four, suit: .diamonds),
            Card(rank: .king, suit: .spades)
        ],
        ipHand: [
            Card(rank: .eight, suit: .clubs),
            Card(rank: .four, suit: .spades),
            Card(rank: .two, suit: .clubs),
            Card(rank: .queen, suit: .hearts),
            Card(rank: .jack, suit: .diamonds)
        ],
        expectedBehavior: "OOP draws 1, IP draws 2, mixed pre-draw betting",
        validationRules: [
            .oopShouldDrawCards(count: 1, frequency: 0.85),
            .ipShouldDrawCards(count: 2, frequency: 0.85),
            .strategyShouldSumToOne,
            .exploitabilityShouldDecrease
        ]
        )
    }

    // SCENARIO 5: Snow Bluff Setup
    static var scenario5_snowBluff: TestScenario {
        return TestScenario(
        name: "Scenario 5: Snow Bluff Potential",
        description: """
        OOP has J-9-7-5-2 (J-high pat - potential snow bluff)
        IP has 10-8-6-4-3 (10-low pat - marginal made hand)

        EXPECTED BEHAVIOR:
        - OOP might stand pat some % to represent strength (snow)
        - OOP more likely to draw 1 (discard J)
        - IP should mostly stand pat (has made 10)
        - Complex mixed strategies expected
        - Post-draw betting depends on draw actions

        This tests advanced bluffing concepts.
        """,
        oopHand: [
            Card(rank: .jack, suit: .hearts),
            Card(rank: .nine, suit: .spades),
            Card(rank: .seven, suit: .clubs),
            Card(rank: .five, suit: .spades),
            Card(rank: .two, suit: .spades)
        ],
        ipHand: [
            Card(rank: .ten, suit: .diamonds),
            Card(rank: .eight, suit: .spades),
            Card(rank: .six, suit: .hearts),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .diamonds)
        ],
        expectedBehavior: "Mixed strategies, possible snow from OOP",
        validationRules: [
            .ipShouldDrawCards(count: 0, frequency: 0.75),
            .strategyShouldSumToOne,
            .exploitabilityShouldDecrease
        ]
        )
    }

    // SCENARIO 6: Complete Garbage vs Playable
    static var scenario6_mixedStrategies: TestScenario {
        return TestScenario(
        name: "Scenario 6: Garbage vs Playable Draw",
        description: """
        OOP has K-K-K-J-J (full house - absolute trash in 2-7)
        IP has 7-5-3-Q-K (two-card draw to premium 7)

        EXPECTED BEHAVIOR:
        - OOP should fold almost always to any bet
        - IP should bet frequently
        - OOP should never stand pat
        - If OOP calls, should draw 3+ cards
        - IP should draw 2 cards

        This tests if solver folds absolute garbage.
        """,
        oopHand: [
            Card(rank: .king, suit: .spades),
            Card(rank: .king, suit: .hearts),
            Card(rank: .king, suit: .clubs),
            Card(rank: .jack, suit: .spades),
            Card(rank: .jack, suit: .hearts)
        ],
        ipHand: [
            Card(rank: .seven, suit: .diamonds),
            Card(rank: .five, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .queen, suit: .diamonds),
            Card(rank: .king, suit: .diamonds)
        ],
        expectedBehavior: "OOP folds trash, IP bets aggressively",
        validationRules: [
            .shouldNotBetWithTrash(threshold: 0.2),
            .ipShouldDrawCards(count: 2, frequency: 0.85),
            .strategyShouldSumToOne,
            .exploitabilityShouldDecrease
        ]
        )
    }

    // MARK: - Test Runner

    public static func runScenario(
        _ scenario: TestScenario,
        iterations: Int = 1000,
        verbose: Bool = true
    ) -> ScenarioResult {

        if verbose {
            printScenarioHeader(scenario)
        }

        // Initialize solver with GPU enabled for better performance
        let solver = DrawPokerCFRSolver(
            smallBlind: 0.5,
            bigBlind: 1.0,
            ante: 0.0,
            effectiveStack: 100.0,
            useGPU: true
        )

        // Track exploitability over time
        var exploitabilityHistory: [Float] = []

        // Run CFR iterations with this specific scenario
        for i in 0..<iterations {
            // Create ranges that only contain these specific hands
            var oopRange = Deuce7Range()
            var ipRange = Deuce7Range()

            oopRange.setHandWeight(scenario.oopHand, weight: 1.0)
            ipRange.setHandWeight(scenario.ipHand, weight: 1.0)

            // Run single iteration
            solver.train(iterations: 1, ranges: (oop: oopRange, ip: ipRange)) { iter, expl in
                // Track exploitability
                if i % 100 == 0 {
                    exploitabilityHistory.append(expl)
                }
            }

            if verbose && i % 100 == 0 {
                print("  Iteration \(i)/\(iterations) - Exploitability: \(String(format: "%.6f", solver.exploitability))")
            }
        }

        if verbose {
            print("\n" + String(repeating: "=", count: 80))
            print("SCENARIO COMPLETE")
            print(String(repeating: "=", count: 80))
        }

        // Analyze strategies
        let analysis = analyzeStrategies(solver: solver, scenario: scenario, verbose: verbose)

        // Validate results
        let validationResults = validateScenario(scenario: scenario, analysis: analysis, exploitabilityHistory: exploitabilityHistory)

        if verbose {
            printValidationResults(validationResults)
        }

        return ScenarioResult(
            scenario: scenario,
            analysis: analysis,
            validationResults: validationResults,
            exploitabilityHistory: exploitabilityHistory,
            finalExploitability: exploitabilityHistory.last ?? 0.0
        )
    }

    // MARK: - Strategy Analysis

    struct StrategyAnalysis {
        let oopPreDrawStrategy: [String: Float]
        let ipPreDrawStrategy: [String: Float]
        let oopDrawStrategy: [Int: Float]
        let ipDrawStrategy: [Int: Float]
        let oopPostDrawStrategy: [String: Float]
        let ipPostDrawStrategy: [String: Float]
    }

    private static func analyzeStrategies(
        solver: DrawPokerCFRSolver,
        scenario: TestScenario,
        verbose: Bool
    ) -> StrategyAnalysis {

        // Classify hands for pre-draw
        let oopPreDrawClass = Deuce7HandEvaluator.classifyPreDraw(scenario.oopHand)
        let ipPreDrawClass = Deuce7HandEvaluator.classifyPreDraw(scenario.ipHand)

        if verbose {
            print("\nHAND CLASSIFICATIONS:")
            print(String(repeating: "-", count: 80))
            print("OOP Hand: \(scenario.oopHand.map { $0.notation }.joined(separator: " "))")
            print("  Pre-Draw Class: \(oopPreDrawClass.rawValue)")
            print("  Evaluation: \(Deuce7HandEvaluator.evaluate(scenario.oopHand).description)")
            print("\nIP Hand: \(scenario.ipHand.map { $0.notation }.joined(separator: " "))")
            print("  Pre-Draw Class: \(ipPreDrawClass.rawValue)")
            print("  Evaluation: \(Deuce7HandEvaluator.evaluate(scenario.ipHand).description)")
            print(String(repeating: "-", count: 80))
        }

        // Query pre-draw strategies (initial action)
        let oopPreDrawStrat = solver.queryStrategy(handClass: oopPreDrawClass, history: [])
        let ipPreDrawStrat = solver.queryStrategy(handClass: ipPreDrawClass, history: [.call])

        // Query draw strategies (after betting is complete)
        let oopDrawStrat = solver.queryStrategy(handClass: oopPreDrawClass, history: [.call, .check])
        let ipDrawStrat = solver.queryStrategy(handClass: ipPreDrawClass, history: [.call, .check, .draw(1)])

        // Query post-draw strategies (after draws complete)
        // This is tricky - we need to bucket the hands AFTER simulated draws
        // For now, use the original hand classes as approximation
        let oopPostDrawStrat = solver.queryStrategy(handClass: oopPreDrawClass, history: [.call, .check, .draw(0), .draw(0)])
        let ipPostDrawStrat = solver.queryStrategy(handClass: ipPreDrawClass, history: [.call, .check, .draw(0), .draw(0), .check])

        if verbose {
            print("\nSTRATEGY ANALYSIS:")
            print(String(repeating: "-", count: 80))

            print("\nPRE-DRAW STRATEGIES:")
            print("  OOP (first to act after posting blind):")
            printStrategyBreakdown(oopPreDrawStrat, actions: ["Fold", "Call", "Raise"])

            print("\n  IP (after OOP calls):")
            printStrategyBreakdown(ipPreDrawStrat, actions: ["Check", "Bet"])

            print("\nDRAW STRATEGIES:")
            print("  OOP (draw count):")
            printStrategyBreakdown(oopDrawStrat, actions: ["Draw 0", "Draw 1", "Draw 2", "Draw 3"])

            print("\n  IP (draw count):")
            printStrategyBreakdown(ipDrawStrat, actions: ["Draw 0", "Draw 1", "Draw 2", "Draw 3"])

            print("\nPOST-DRAW STRATEGIES:")
            print("  OOP (after draws):")
            printStrategyBreakdown(oopPostDrawStrat, actions: ["Check", "Bet"])

            print("\n  IP (after OOP checks):")
            printStrategyBreakdown(ipPostDrawStrat, actions: ["Check", "Bet"])

            print(String(repeating: "-", count: 80))
        }

        // Convert to dictionaries with bounds checking
        let oopPreDraw = [
            "Fold": oopPreDrawStrat.count > 0 ? oopPreDrawStrat[0] : 0.0,
            "Call": oopPreDrawStrat.count > 1 ? oopPreDrawStrat[1] : 0.0,
            "Raise": oopPreDrawStrat.count > 2 ? oopPreDrawStrat[2] : 0.0
        ]
        let ipPreDraw = [
            "Check": ipPreDrawStrat.count > 0 ? ipPreDrawStrat[0] : 0.0,
            "Bet": ipPreDrawStrat.count > 1 ? ipPreDrawStrat[1] : 0.0
        ]
        let oopDraw = [
            0: oopDrawStrat.count > 0 ? oopDrawStrat[0] : 0.0,
            1: oopDrawStrat.count > 1 ? oopDrawStrat[1] : 0.0,
            2: oopDrawStrat.count > 2 ? oopDrawStrat[2] : 0.0,
            3: oopDrawStrat.count > 3 ? oopDrawStrat[3] : 0.0
        ]
        let ipDraw = [
            0: ipDrawStrat.count > 0 ? ipDrawStrat[0] : 0.0,
            1: ipDrawStrat.count > 1 ? ipDrawStrat[1] : 0.0,
            2: ipDrawStrat.count > 2 ? ipDrawStrat[2] : 0.0,
            3: ipDrawStrat.count > 3 ? ipDrawStrat[3] : 0.0
        ]
        let oopPostDraw = [
            "Check": oopPostDrawStrat.count > 0 ? oopPostDrawStrat[0] : 0.0,
            "Bet": oopPostDrawStrat.count > 1 ? oopPostDrawStrat[1] : 0.0
        ]
        let ipPostDraw = [
            "Check": ipPostDrawStrat.count > 0 ? ipPostDrawStrat[0] : 0.0,
            "Bet": ipPostDrawStrat.count > 1 ? ipPostDrawStrat[1] : 0.0
        ]

        return StrategyAnalysis(
            oopPreDrawStrategy: oopPreDraw,
            ipPreDrawStrategy: ipPreDraw,
            oopDrawStrategy: oopDraw,
            ipDrawStrategy: ipDraw,
            oopPostDrawStrategy: oopPostDraw,
            ipPostDrawStrategy: ipPostDraw
        )
    }

    private static func printStrategyBreakdown(_ strategy: [Float], actions: [String]) {
        for (i, action) in actions.enumerated() {
            if i < strategy.count {
                let pct = strategy[i] * 100
                let bar = String(repeating: "█", count: Int(pct / 2))
                print("    \(action): \(String(format: "%5.1f%%", pct)) \(bar)")
            }
        }
    }

    // MARK: - Validation

    public struct ValidationResult {
        let rule: TestScenario.ValidationRule
        let passed: Bool
        let message: String
    }

    public struct ScenarioResult {
        let scenario: TestScenario
        let analysis: StrategyAnalysis
        let validationResults: [ValidationResult]
        let exploitabilityHistory: [Float]
        let finalExploitability: Float

        var allValidationsPassed: Bool {
            validationResults.allSatisfy { $0.passed }
        }

        var hasErrors: Bool {
            !allValidationsPassed
        }

        var summary: String {
            var output = ""

            output += "\(scenario.name)\n"
            output += String(repeating: "=", count: 70) + "\n"
            output += "\(scenario.description)\n\n"

            output += "Final Exploitability: \(String(format: "%.4f", finalExploitability)) BB/hand\n"
            output += "Convergence: \(exploitabilityHistory.count) iterations\n\n"

            output += "Validation Results:\n"
            for result in validationResults {
                let status = result.passed ? "✅" : "❌"
                output += "  \(status) \(result.message)\n"
            }

            return output
        }
    }

    private static func validateScenario(
        scenario: TestScenario,
        analysis: StrategyAnalysis,
        exploitabilityHistory: [Float]
    ) -> [ValidationResult] {

        var results: [ValidationResult] = []

        for rule in scenario.validationRules {
            let result = validateRule(rule, analysis: analysis, exploitabilityHistory: exploitabilityHistory)
            results.append(result)
        }

        return results
    }

    private static func validateRule(
        _ rule: TestScenario.ValidationRule,
        analysis: StrategyAnalysis,
        exploitabilityHistory: [Float]
    ) -> ValidationResult {

        switch rule {
        case .oopShouldBetFrequency(let min, let max, let description):
            let betFreq = analysis.oopPreDrawStrategy["Raise"] ?? 0.0
            let passed = betFreq >= min && betFreq <= max
            return ValidationResult(
                rule: rule,
                passed: passed,
                message: "\(description): \(String(format: "%.1f%%", betFreq * 100)) (expected \(String(format: "%.0f%%", min * 100))-\(String(format: "%.0f%%", max * 100)))"
            )

        case .ipShouldFoldFrequency(let min, let max, let description):
            // IP fold is implicit - if IP doesn't call/check, they fold
            // In our pre-draw strategy, we look at check vs bet
            // This is a simplification - in reality we'd need to track fold explicitly
            let nonActionFreq = 1.0 - (analysis.ipPreDrawStrategy["Check"] ?? 0.0) - (analysis.ipPreDrawStrategy["Bet"] ?? 0.0)
            let passed = nonActionFreq >= min && nonActionFreq <= max
            return ValidationResult(
                rule: rule,
                passed: passed,
                message: "\(description): \(String(format: "%.1f%%", nonActionFreq * 100))"
            )

        case .oopShouldDrawCards(let count, let frequency):
            let actualFreq = analysis.oopDrawStrategy[count] ?? 0.0
            let passed = actualFreq >= frequency
            return ValidationResult(
                rule: rule,
                passed: passed,
                message: "OOP should draw \(count) cards \(String(format: "%.0f%%", frequency * 100))+ of the time: \(String(format: "%.1f%%", actualFreq * 100))"
            )

        case .ipShouldDrawCards(let count, let frequency):
            let actualFreq = analysis.ipDrawStrategy[count] ?? 0.0
            let passed = actualFreq >= frequency
            return ValidationResult(
                rule: rule,
                passed: passed,
                message: "IP should draw \(count) cards \(String(format: "%.0f%%", frequency * 100))+ of the time: \(String(format: "%.1f%%", actualFreq * 100))"
            )

        case .exploitabilityShouldDecrease:
            if exploitabilityHistory.count < 2 {
                return ValidationResult(
                    rule: rule,
                    passed: true,
                    message: "Exploitability tracking: insufficient data"
                )
            }

            let first = exploitabilityHistory.first ?? 0.0
            let last = exploitabilityHistory.last ?? 0.0
            let decreased = last < first || (last - first).magnitude < 0.0001

            return ValidationResult(
                rule: rule,
                passed: decreased,
                message: "Exploitability should decrease: \(String(format: "%.6f", first)) → \(String(format: "%.6f", last))"
            )

        case .strategyShouldSumToOne:
            // Check if all strategies sum to approximately 1.0
            var allValid = true
            var issues: [String] = []

            let checkSum: ([Float], String) -> Void = { strategy, name in
                let sum = strategy.reduce(0, +)
                if abs(sum - 1.0) > 0.01 {
                    allValid = false
                    issues.append("\(name): \(String(format: "%.3f", sum))")
                }
            }

            checkSum(Array(analysis.oopPreDrawStrategy.values), "OOP Pre-Draw")
            checkSum(Array(analysis.ipPreDrawStrategy.values), "IP Pre-Draw")
            checkSum(Array(analysis.oopDrawStrategy.values), "OOP Draw")
            checkSum(Array(analysis.ipDrawStrategy.values), "IP Draw")
            checkSum(Array(analysis.oopPostDrawStrategy.values), "OOP Post-Draw")
            checkSum(Array(analysis.ipPostDrawStrategy.values), "IP Post-Draw")

            return ValidationResult(
                rule: rule,
                passed: allValid,
                message: "All strategies should sum to 1.0" + (issues.isEmpty ? "" : " (issues: \(issues.joined(separator: ", ")))")
            )

        case .shouldNotFoldNuts:
            let foldFreq = analysis.oopPreDrawStrategy["Fold"] ?? 0.0
            let passed = foldFreq < 0.05
            return ValidationResult(
                rule: rule,
                passed: passed,
                message: "Should not fold the nuts: fold frequency \(String(format: "%.1f%%", foldFreq * 100))"
            )

        case .shouldNotBetWithTrash(let threshold):
            let betFreq = analysis.oopPreDrawStrategy["Raise"] ?? 0.0
            let passed = betFreq < threshold
            return ValidationResult(
                rule: rule,
                passed: passed,
                message: "Should not bet trash frequently: bet frequency \(String(format: "%.1f%%", betFreq * 100)) (threshold \(String(format: "%.0f%%", threshold * 100)))"
            )
        }
    }

    private static func printValidationResults(_ results: [ValidationResult]) {
        print("\nVALIDATION RESULTS:")
        print(String(repeating: "=", count: 80))

        var passedCount = 0
        var failedCount = 0

        for result in results {
            let status = result.passed ? "✓ PASS" : "✗ FAIL"
            let color = result.passed ? "" : "⚠️ "
            print("\(color)\(status): \(result.message)")

            if result.passed {
                passedCount += 1
            } else {
                failedCount += 1
            }
        }

        print(String(repeating: "=", count: 80))
        print("Summary: \(passedCount) passed, \(failedCount) failed out of \(results.count) total")
        print(String(repeating: "=", count: 80))
    }

    private static func printScenarioHeader(_ scenario: TestScenario) {
        print("\n" + String(repeating: "=", count: 80))
        print(scenario.name.uppercased())
        print(String(repeating: "=", count: 80))
        print(scenario.description)
        print(String(repeating: "=", count: 80))
        print("\nRunning CFR iterations...")
    }

    // MARK: - Batch Runner

    public static func runAllScenarios(iterations: Int = 500, verbose: Bool = true) -> [ScenarioResult] {
        var results: [ScenarioResult] = []

        print("\n" + String(repeating: "#", count: 80))
        print("# RUNNING ALL DEBUG SCENARIOS")
        print("# Iterations per scenario: \(iterations)")
        print(String(repeating: "#", count: 80))

        for (index, scenario) in allScenarios.enumerated() {
            print("\n\n[\(index + 1)/\(allScenarios.count)] Starting: \(scenario.name)")

            let result = runScenario(scenario, iterations: iterations, verbose: verbose)
            results.append(result)

            print("\n[\(index + 1)/\(allScenarios.count)] Completed: \(scenario.name)")
            print("   Validations: \(result.validationResults.filter { $0.passed }.count)/\(result.validationResults.count) passed")
            print("   Final Exploitability: \(String(format: "%.6f", result.finalExploitability))")
        }

        // Print summary
        print("\n\n" + String(repeating: "#", count: 80))
        print("# SUMMARY OF ALL SCENARIOS")
        print(String(repeating: "#", count: 80))

        for (index, result) in results.enumerated() {
            let status = result.allValidationsPassed ? "✓" : "✗"
            print("\(status) [\(index + 1)] \(result.scenario.name)")
            print("     \(result.validationResults.filter { $0.passed }.count)/\(result.validationResults.count) validations passed")
        }

        let allPassed = results.allSatisfy { $0.allValidationsPassed }
        print(String(repeating: "#", count: 80))
        if allPassed {
            print("# ✓ ALL SCENARIOS PASSED")
        } else {
            print("# ✗ SOME SCENARIOS FAILED - REVIEW RESULTS ABOVE")
        }
        print(String(repeating: "#", count: 80))

        return results
    }
}

// MARK: - Deuce7Range Extension for Testing

extension Deuce7Range {
    /// Set weight for a specific hand (for testing scenarios)
    mutating func setHandWeight(_ hand: [Card], weight: Float) {
        guard hand.count == 5 else { return }

        // Classify the hand using pre-draw classification
        let preDrawClass = Deuce7HandEvaluator.classifyPreDraw(hand)

        // Set the weight for this pre-draw class
        self.setPreDrawWeight(weight, for: preDrawClass)

        // ALSO set the weight for the HandCategory so sampleHand() can work
        // Classify using the simple hand category system
        let category = Deuce7Range.classify(hand)
        self.setCategoryWeight(weight, for: category)
    }

    /// Create a range with only one specific hand class
    static func singleHand(_ hand: [Card]) -> Deuce7Range {
        var range = Deuce7Range()
        range.setHandWeight(hand, weight: 1.0)
        return range
    }
}
