# Test Scenario Runner - Usage Guide

A command-line test runner for debugging the 2-7 Single Draw CFR solver with predefined game scenarios.

## Quick Start

```bash
# List all available scenarios
.build/release/poker-solver --test-scenarios --list

# Run all 6 scenarios (1000 iterations each)
.build/release/poker-solver --test-scenarios

# Run a specific scenario
.build/release/poker-solver --test-scenarios 1

# Quick sanity check (3 scenarios with 100 iterations)
.build/release/poker-solver --test-scenarios --quick

# Custom iteration count
.build/release/poker-solver --test-scenarios --iterations 5000

# Quiet mode (less verbose output)
.build/release/poker-solver --test-scenarios --quiet
```

## Available Scenarios

The test runner includes 6 predefined scenarios with known optimal strategies:

1. **Nuts vs Trash** - 7-5-4-3-2 vs J-9-8-7-6 (extreme hand strengths)
2. **One-Card Draw Battle** - Rough 8 draw vs smooth 7 draw (mixed strategies)
3. **Made Hand Showdown** - 9-low vs 8-low (value betting patterns)
4. **Drawing Hands** - Multiple one-card draws (complex equilibrium)
5. **Snow Bluff Potential** - J-high vs drawing hand (bluffing dynamics)
6. **Garbage vs Playable** - Full house vs decent draw (fold equity)

## What The Tests Validate

Each scenario includes automatic validation rules that check for:

- ✅ Strategy probabilities summing to 1.0
- ✅ Exploitability decreasing over iterations
- ✅ Not folding the nuts
- ✅ Not betting with trash hands
- ✅ Appropriate betting/folding frequencies
- ✅ Draw decisions matching hand strength

## Understanding the Output

When you run a scenario, you'll see:

```
[1/6] Scenario 1: Nuts vs Trash
──────────────────────────────────────────────────────────────────
OOP has 7-5-4-3-2 (the absolute nuts - best possible hand in 2-7)
IP has J-9-8-7-6 (complete trash - terrible hand)

Final Exploitability: 0.0012 BB/hand
Convergence: 1000 iterations

Validation Results:
  ✅ OOP should bet aggressively: 98.2% (expected 90%-100%)
  ✅ IP should fold almost always: 99.1% (expected 95%-100%)
  ✅ Exploitability decreasing
  ✅ Strategies sum to 1.0

✅ PASSED
```

## Integration with Your Code

To use these scenarios in your own debugging workflow:

```swift
import GameScenarios

// Run a single scenario
let result = GameScenarios.runScenario(
    GameScenarios.scenario1_nutsVsTrash,
    iterations: 1000,
    verbose: true
)

print(result.summary)

if result.allValidationsPassed {
    print("✅ Scenario passed!")
} else {
    print("❌ Found issues:")
    for validation in result.validationResults where !validation.passed {
        print("  - \(validation.message)")
    }
}
```

## Common Issues These Tests Catch

- **Reversed payoff signs** - If OOP bets trash and folds nuts
- **Broken hand evaluation** - If 9-low beats 8-low
- **Action generation bugs** - If invalid actions are allowed
- **Regret update errors** - If exploitability increases
- **Draw simulation issues** - If draw decisions don't make sense

## Files Created

- `/Sources/Debug/GameScenarios.swift` - Core debug tool with scenarios
- `/Sources/Debug/ScenarioRunner.swift` - Command-line runner
- `/Sources/Debug/IntegrationExample.swift` - Code examples
- `/Sources/Debug/README.md` - Full documentation

## Next Steps

1. **Run the scenarios** to see if they all pass
2. **Review failures** - If any scenario fails, the validation messages will tell you what's wrong
3. **Fix the bugs** identified by the failing tests
4. **Re-run** until all scenarios pass

When all scenarios pass with low exploitability (< 0.01 BB/hand), your solver is working correctly!
