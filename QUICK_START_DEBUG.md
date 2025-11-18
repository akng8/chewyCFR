# Quick Start: Debug Your 2-7 CFR Solver in 5 Minutes

## Step 1: Add to Your main.swift (30 seconds)

```swift
import Foundation

// Quick sanity check
let result = GameScenarios.runScenario(
    GameScenarios.scenario1_nutsVsTrash,
    iterations: 100,
    verbose: true
)

print("\nTest \(result.allValidationsPassed ? "✓ PASSED" : "✗ FAILED")")
```

## Step 2: Build and Run (1 minute)

```bash
cd /Users/chewy/claude/PokerSolverMetal\ 2
swift build
swift run
```

## Step 3: Interpret Results (3 minutes)

### ✓ If Test Passes
Your solver correctly:
- Evaluates hand strength (7-5-4-3-2 is nuts)
- Generates valid strategies (sum to 1.0)
- Bets aggressively with the nuts
- Stands pat with strong hands

**Next Step:** Run all scenarios
```swift
let results = GameScenarios.runAllScenarios(iterations: 500, verbose: true)
```

### ✗ If Test Fails

**Problem: "Strategies don't sum to 1.0"**
```
Fix: Check getAvailableActions() and strategy normalization
File: DrawPokerCFRSolver.swift, lines 802-839 and 1022-1062
```

**Problem: "Folding the nuts > 5%"**
```
Fix: Check payoff calculation - signs might be reversed
File: DrawPokerCFRSolver.swift, lines 747-768
Verify: In 2-7, LOWER hand wins (7-5-4-3-2 beats J-9-8-7-6)
```

**Problem: "Illogical draw counts"**
```
Fix: Check draw simulation and hand classification
Files: DrawPokerCFRSolver.swift (lines 953-1020)
       Deuce7HandEvaluator.swift (lines 189-253)
```

**Problem: "Exploitability not decreasing"**
```
Fix: Run more iterations (try 1000+) or check regret updates
File: DrawPokerCFRSolver.swift, lines 1064-1094
```

## Common Quick Fixes

### Issue: Import Error
```swift
// Make sure GameScenarios.swift is in Sources/Debug/
// and your Package.swift includes it in targets
```

### Issue: Can't Find Scenario
```swift
// Full path:
GameScenarios.scenario1_nutsVsTrash
GameScenarios.scenario2_oneCardDraws
GameScenarios.scenario3_patVsPat
GameScenarios.scenario4_drawingHands
GameScenarios.scenario5_snowBluff
GameScenarios.scenario6_mixedStrategies
```

### Issue: Too Slow
```swift
// Reduce iterations for quick testing
let result = GameScenarios.runScenario(
    GameScenarios.scenario1_nutsVsTrash,
    iterations: 50,  // ← Faster but less accurate
    verbose: false   // ← Less output
)
```

## What Success Looks Like

```
VALIDATION RESULTS:
✓ PASS: Should not fold the nuts: fold frequency 2.3%
✓ PASS: OOP should bet/raise 60%+ with the nuts: 87.5%
✓ PASS: OOP should draw 0 cards 95%+ of the time: 98.5%
✓ PASS: All strategies should sum to 1.0
✓ PASS: Exploitability should decrease: 0.125000 → 0.001234

Summary: 5 passed, 0 failed out of 5 total
```

## Next Steps After Success

1. **Run all 6 scenarios** (10 minutes)
   ```swift
   let results = GameScenarios.runAllScenarios(iterations: 500, verbose: true)
   ```

2. **Test custom scenarios** (as needed)
   - See `Sources/Debug/IntegrationExample.swift` for examples

3. **Analyze convergence** (5 minutes)
   ```swift
   // See IntegrationExample.swift, line 145: analyzeConvergence()
   ```

## Files Created for You

| File | Purpose | Size |
|------|---------|------|
| `Sources/Debug/GameScenarios.swift` | Main debug tool with 6 scenarios | 694 lines |
| `Sources/Debug/IntegrationExample.swift` | Copy-paste code examples | 286 lines |
| `Sources/Debug/README.md` | Full documentation | 8.7 KB |
| `DEBUG_SCENARIOS_SUMMARY.md` | Overview and guide | 8.8 KB |
| `DEBUG_TOOL_STRUCTURE.txt` | Visual structure diagram | 18 KB |
| `test_debug_scenarios.swift` | Standalone test runner | 9.6 KB |

## Get Help

**Question:** What if I don't know which scenario is failing?
**Answer:** Run all scenarios and look for patterns:
```swift
let results = GameScenarios.runAllScenarios(iterations: 500, verbose: false)
for result in results {
    if !result.allValidationsPassed {
        print("Failed: \(result.scenario.name)")
        for v in result.validationResults where !v.passed {
            print("  \(v.message)")
        }
    }
}
```

**Question:** How many iterations do I need?
**Answer:**
- Quick test: 100 iterations (~30 seconds)
- Normal test: 500-1000 iterations (~2 minutes)
- Thorough test: 5000+ iterations (~10 minutes)

**Question:** Can I test just one aspect (like draw counts)?
**Answer:** Yes! Create a custom scenario with only specific validation rules:
```swift
let customScenario = GameScenarios.TestScenario(
    name: "Test Draw Counts Only",
    description: "...",
    oopHand: [...],
    ipHand: [...],
    expectedBehavior: "...",
    validationRules: [
        .oopShouldDrawCards(count: 0, frequency: 0.9),
        .ipShouldDrawCards(count: 1, frequency: 0.9)
    ]
)
```

## Emergency Debugging

If everything is failing badly:

1. **Verify hand evaluation**
   ```swift
   let nuts = [
       Card(rank: .seven, suit: .spades),
       Card(rank: .five, suit: .diamonds),
       Card(rank: .four, suit: .clubs),
       Card(rank: .three, suit: .hearts),
       Card(rank: .two, suit: .spades)
   ]
   let eval = Deuce7HandEvaluator.evaluate(nuts)
   print(eval.description)  // Should be "High Card: 7-5-4-3-2"
   print(Deuce7HandEvaluator.isNuts(nuts))  // Should be true
   ```

2. **Check payoff signs**
   ```swift
   // Lower hand should WIN in 2-7
   // 7-5-4-3-2 (best) should beat J-9-8-7-6 (worse)
   ```

3. **Verify action generation**
   ```swift
   // Print all available actions at each node
   // Make sure they make sense (can't draw 4 cards, etc.)
   ```

## Success Criteria

Your solver is working if:
- ✓ All 6 scenarios pass validation
- ✓ Exploitability < 0.01 after 5000 iterations
- ✓ Strong hands bet, weak hands fold
- ✓ Draw counts match hand strength
- ✓ Strategies sum to 1.0

**You're done!** Your 2-7 Single Draw CFR solver is validated and working correctly.

---

For full details, see: `Sources/Debug/README.md`

For code examples, see: `Sources/Debug/IntegrationExample.swift`

For overview, see: `DEBUG_SCENARIOS_SUMMARY.md`
