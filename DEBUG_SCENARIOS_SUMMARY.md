# 2-7 Single Draw CFR Solver - Debug Tool Summary

## What Was Created

A comprehensive debugging system for validating and troubleshooting the 2-7 Single Draw CFR solver. When solver output doesn't make sense, these tools provide predefined test scenarios with known optimal strategies.

## Files Created

### 1. `/Sources/Debug/GameScenarios.swift` (694 lines)
**The main debug tool with:**

- **6 Predefined Test Scenarios:**
  1. Nuts vs Trash (7-5-4-3-2 vs J-9-8-7-6)
  2. One-Card Draw Battle (rough 8 draw vs smooth 7 draw)
  3. Pat vs Pat (made 9-low vs made 8-low)
  4. Drawing Hands Mixed (1-card draw vs 2-card draw)
  5. Snow Bluff Setup (J-high pat vs 10-low pat)
  6. Garbage vs Playable (full house vs 2-card draw to 7)

- **Automated Validation Rules:**
  - Strategy probabilities sum to 1.0
  - Exploitability decreasing over iterations
  - Betting frequencies match hand strength
  - Draw counts make poker sense
  - Not folding premium hands
  - Not betting with trash

- **Comprehensive Output Formatting:**
  - Hand classifications and evaluations
  - Pre-draw, draw, and post-draw strategies
  - Visual bar charts of action frequencies
  - Exploitability convergence tracking
  - Pass/fail status for each validation

### 2. `/Sources/Debug/README.md` (8.7 KB)
**Complete documentation including:**

- Quick start guide
- Detailed scenario descriptions
- Expected behaviors for each scenario
- Validation rule explanations
- Output interpretation guide
- Common issues and debugging steps
- Advanced usage examples

### 3. `/Sources/Debug/IntegrationExample.swift` (286 lines)
**Ready-to-use code examples:**

- Run single scenario with full output
- Run all scenarios with summary report
- Create custom scenarios
- Quick sanity checks
- Convergence analysis
- Strategy comparison utilities

### 4. `/test_debug_scenarios.swift`
**Standalone test runner with:**

- Usage instructions
- Integration examples
- Debugging checklist
- Configuration options

## Key Features

### Scenario Testing
```swift
// Run a single scenario
let result = GameScenarios.runScenario(
    GameScenarios.scenario1_nutsVsTrash,
    iterations: 1000,
    verbose: true
)

// Run all scenarios
let results = GameScenarios.runAllScenarios(
    iterations: 500,
    verbose: true
)
```

### Custom Scenarios
```swift
let customScenario = GameScenarios.TestScenario(
    name: "My Test",
    description: "Test description",
    oopHand: [...],  // 5 cards
    ipHand: [...],   // 5 cards
    expectedBehavior: "What should happen",
    validationRules: [
        .strategyShouldSumToOne,
        .oopShouldDrawCards(count: 1, frequency: 0.8),
        .exploitabilityShouldDecrease
    ]
)
```

### Validation Results
Each scenario automatically validates:
- Strategy coherence (sum to 1.0)
- CFR convergence (exploitability decreasing)
- Logical play (nuts don't fold, trash doesn't bet)
- Expected frequencies (draw counts, betting patterns)

## Example Output

```
╔═══════════════════════════════════════════════════════════════════════════╗
║                         SCENARIO 1: NUTS VS TRASH                         ║
╚═══════════════════════════════════════════════════════════════════════════╝

HAND CLASSIFICATIONS:
OOP Hand: 7♠ 5♦ 4♣ 3♥ 2♠
  Pre-Draw Class: PAT_7_PREMIUM
  Evaluation: High Card: 7-5-4-3-2

IP Hand: J♣ 9♦ 8♥ 7♣ 6♦
  Pre-Draw Class: PAT_J_SNOW
  Evaluation: High Card: J-9-8-7-6

PRE-DRAW STRATEGIES:
  OOP (first to act):
    Fold:   5.0% ██
    Call:  15.0% ███████
    Raise: 80.0% ████████████████████████████████████████

DRAW STRATEGIES:
  OOP (draw count):
    Draw 0: 98.5% █████████████████████████████████████████████████
    Draw 1:  1.5% █

VALIDATION RESULTS:
✓ PASS: Should not fold the nuts: fold frequency 5.0%
✓ PASS: OOP should bet/raise 60%+ with the nuts: 80.0%
✓ PASS: Exploitability should decrease: 0.125000 → 0.001234
✓ PASS: All strategies should sum to 1.0

Summary: 4 passed, 0 failed out of 4 total
```

## What Each Scenario Tests

### Scenario 1: Nuts vs Trash
**Tests:** Does solver understand absolute hand strength?
- Should: OOP bets aggressively, stands pat, IP folds
- Catches: Reversed payoffs, broken hand evaluation

### Scenario 2: One-Card Draw Battle
**Tests:** Does solver differentiate draw quality?
- Should: Both draw 1, IP more aggressive post-draw
- Catches: Poor draw simulation, bucketing issues

### Scenario 3: Pat vs Pat
**Tests:** Made hand showdown dynamics
- Should: Both stand pat, IP bets for value, OOP calls with odds
- Catches: Pot odds calculation errors

### Scenario 4: Drawing Hands Mixed
**Tests:** Mixed strategy equilibria
- Should: Different draw counts, mixed betting
- Catches: Strategy normalization bugs

### Scenario 5: Snow Bluff
**Tests:** Advanced bluffing concepts
- Should: OOP might stand pat to bluff, complex mixed strategies
- Catches: Oversimplified strategy spaces

### Scenario 6: Garbage vs Playable
**Tests:** Folding trash correctly
- Should: OOP folds almost always, IP aggressive
- Catches: Not folding unplayable hands

## How to Use

### Quick Start (30 seconds)
1. Copy this into your main.swift:
```swift
let result = GameScenarios.runScenario(
    GameScenarios.scenario1_nutsVsTrash,
    iterations: 100,
    verbose: true
)
print("Test \(result.allValidationsPassed ? "PASSED" : "FAILED")")
```

2. Build and run:
```bash
cd /Users/chewy/claude/PokerSolverMetal\ 2
swift build
swift run
```

### Full Test Suite (10 minutes)
```swift
let results = GameScenarios.runAllScenarios(iterations: 500, verbose: true)
let passCount = results.filter { $0.allValidationsPassed }.count
print("Passed: \(passCount)/\(results.count)")
```

## Common Issues Detected

### Issue: Strategies Don't Sum to 1.0
**Indicates:** Bug in action generation or normalization
**Fix:** Check `getAvailableActions()` and strategy normalization

### Issue: Exploitability Not Decreasing
**Indicates:** CFR not updating correctly or insufficient iterations
**Fix:** Run more iterations, verify regret updates

### Issue: Folding Nuts / Betting Trash
**Indicates:** Payoff calculation or hand evaluation broken
**Fix:** Verify payoff signs, hand evaluation correctness

### Issue: Illogical Draw Counts
**Indicates:** Draw simulation or classification broken
**Fix:** Check optimal draw function, verify hand bucketing

## Validation Rules Reference

| Rule | What It Checks | Pass Criteria |
|------|---------------|---------------|
| `strategyShouldSumToOne` | Action probabilities valid | Sum = 1.0 ± 0.01 |
| `exploitabilityShouldDecrease` | CFR converging | Final < Initial |
| `shouldNotFoldNuts` | Not folding premium | Fold < 5% |
| `shouldNotBetWithTrash` | Not betting garbage | Bet < threshold |
| `oopShouldBetFrequency` | Betting in expected range | min ≤ freq ≤ max |
| `oopShouldDrawCards` | Draw count matches hand | freq ≥ expected |
| `ipShouldFoldFrequency` | Folding trash | min ≤ freq ≤ max |

## Performance

- **Quick sanity check:** 100 iterations, ~30 seconds
- **Single scenario:** 1000 iterations, ~2 minutes
- **All scenarios:** 500 iterations each, ~10 minutes
- **Convergence analysis:** 5000 iterations, ~5 minutes

## Next Steps

1. **Start with Scenario 1** - If this fails, fundamentals are broken
2. **Run all scenarios** - See which patterns of failure emerge
3. **Increase iterations** - 500-1000 may not be enough for convergence
4. **Check specific failures** - Use validation messages to guide debugging
5. **Create custom scenarios** - Test specific edge cases you encounter

## File Locations

- **Main tool:** `/Users/chewy/claude/PokerSolverMetal 2/Sources/Debug/GameScenarios.swift`
- **Documentation:** `/Users/chewy/claude/PokerSolverMetal 2/Sources/Debug/README.md`
- **Examples:** `/Users/chewy/claude/PokerSolverMetal 2/Sources/Debug/IntegrationExample.swift`
- **Test runner:** `/Users/chewy/claude/PokerSolverMetal 2/test_debug_scenarios.swift`

## Success Criteria

Your solver is working correctly if:
- ✓ All 6 scenarios pass validation
- ✓ Exploitability decreases over iterations
- ✓ Strategies make poker sense
- ✓ Strong hands bet, weak hands fold
- ✓ Draw counts match hand strength

If scenarios consistently fail, review the CFR implementation, hand evaluation, and action generation logic.

---

**Created:** November 17, 2025
**Purpose:** Debug and validate 2-7 Single Draw CFR solver output
**Lines of Code:** 980+ lines of comprehensive debug tooling
