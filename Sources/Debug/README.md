# 2-7 Single Draw CFR Solver - Debug Tools

## Overview

This directory contains comprehensive debugging tools for the 2-7 Single Draw CFR solver. When your solver output doesn't make sense, use these test scenarios to validate behavior and identify issues.

## Files

- **GameScenarios.swift** - Predefined test scenarios with known optimal strategies and validation rules

## Quick Start

### Run a Single Scenario

```swift
import Foundation

// Run Scenario 1: Nuts vs Trash
let result = GameScenarios.runScenario(
    GameScenarios.scenario1_nutsVsTrash,
    iterations: 1000,
    verbose: true
)

// Check if all validations passed
if result.allValidationsPassed {
    print("✓ Scenario passed all validations!")
} else {
    print("✗ Some validations failed - review output above")
}
```

### Run All Scenarios

```swift
// Run all 6 predefined scenarios
let results = GameScenarios.runAllScenarios(
    iterations: 500,
    verbose: true
)

// Print summary
for result in results {
    let status = result.allValidationsPassed ? "✓" : "✗"
    print("\(status) \(result.scenario.name)")
}
```

## Predefined Scenarios

### Scenario 1: Nuts vs Trash
**Setup:** OOP has 7-5-4-3-2 (absolute nuts), IP has J-9-8-7-6 (trash)

**Expected Behavior:**
- OOP should bet/raise aggressively (60%+)
- OOP should stand pat (draw 0)
- IP should fold heavily (70%+)
- IP should draw 3 cards if calling

**What This Tests:** Basic hand strength understanding

---

### Scenario 2: One-Card Draw Battle
**Setup:** OOP has 8-7-6-5-4 (rough 8 draw), IP has 7-6-5-4-3 (smooth 7 draw)

**Expected Behavior:**
- Both players draw 1 card (90%+ frequency)
- IP more aggressive post-draw (better draw quality)
- OOP should check/call more often

**What This Tests:** Draw quality differentiation

---

### Scenario 3: Made Hand vs Better Made Hand
**Setup:** OOP has 9-7-6-4-2 (made 9), IP has 8-6-5-3-2 (made 8)

**Expected Behavior:**
- Both stand pat (85-90%+)
- IP bets for value post-draw
- OOP calls with pot odds (not crushed)

**What This Tests:** Pat hand showdown dynamics

---

### Scenario 4: Drawing Hands with Mixed Strategies
**Setup:** OOP has 9-6-5-4-K (1-card draw), IP has 8-4-2-Q-J (2-card draw)

**Expected Behavior:**
- OOP draws 1, IP draws 2
- Mixed pre-draw betting strategies
- IP more cautious (weaker draw)

**What This Tests:** Mixed strategy equilibria

---

### Scenario 5: Snow Bluff Potential
**Setup:** OOP has J-9-7-5-2 (J-high pat), IP has 10-8-6-4-3 (10-low pat)

**Expected Behavior:**
- Complex mixed strategies
- OOP might stand pat to bluff (snow)
- IP mostly stands pat (made 10)

**What This Tests:** Advanced bluffing concepts

---

### Scenario 6: Garbage vs Playable Draw
**Setup:** OOP has K-K-K-J-J (full house - trash), IP has 7-5-3-Q-K (2-card draw)

**Expected Behavior:**
- OOP should fold almost always
- IP should bet aggressively
- OOP should never stand pat
- IP draws 2 cards

**What This Tests:** Trash hand folding behavior

## Validation Rules

Each scenario includes automatic validation rules:

### Strategy Validation
- `strategyShouldSumToOne` - All action frequencies sum to 1.0 (±0.01)
- `shouldNotFoldNuts` - Never fold premium hands (< 5% frequency)
- `shouldNotBetWithTrash` - Don't bet trash frequently

### Frequency Validation
- `oopShouldBetFrequency(min, max)` - Betting frequency in range
- `ipShouldFoldFrequency(min, max)` - Folding frequency in range
- `oopShouldDrawCards(count, frequency)` - Draw count frequency
- `ipShouldDrawCards(count, frequency)` - Draw count frequency

### Convergence Validation
- `exploitabilityShouldDecrease` - CFR is converging toward Nash equilibrium

## Understanding the Output

### Strategy Breakdown Format

```
PRE-DRAW STRATEGIES:
  OOP (first to act after posting blind):
    Fold:  15.0% ███████
    Call:  60.0% ██████████████████████████████
    Raise: 25.0% ████████████

  IP (after OOP calls):
    Check: 70.0% ███████████████████████████████████
    Bet:   30.0% ███████████████
```

### Interpreting Results

**Good Signs:**
- Exploitability decreasing over iterations
- Strategies sum to 1.0
- Strong hands betting/raising frequently
- Weak hands folding frequently
- Draw counts match hand strength

**Warning Signs:**
- Exploitability increasing or flat
- Strategies don't sum to 1.0 (bugs in action generation)
- Nuts folding frequently (> 5%)
- Trash betting frequently (> 20%)
- Illogical draw counts (pat hands drawing, trash standing pat)

## Debugging Workflow

1. **Run All Scenarios First**
   ```swift
   let results = GameScenarios.runAllScenarios(iterations: 500)
   ```

2. **Identify Failing Scenarios**
   - Check which validations failed
   - Look for patterns (all scenarios fail same rule?)

3. **Deep Dive on One Scenario**
   ```swift
   let result = GameScenarios.runScenario(
       GameScenarios.scenario1_nutsVsTrash,
       iterations: 2000,
       verbose: true
   )
   ```

4. **Check Strategy Output**
   - Are strategies making poker sense?
   - Do they sum to 1.0?
   - Is the solver learning over iterations?

5. **Verify CFR Implementation**
   - Check regret updates
   - Verify reach probabilities
   - Confirm action generation is correct

## Common Issues and Solutions

### Issue: Strategies Don't Sum to 1.0
**Likely Cause:** Bug in action generation or strategy normalization

**Debug Steps:**
1. Check `getAvailableActions()` returns correct actions
2. Verify strategy normalization in `getStrategy()`
3. Ensure regret matching is correct

---

### Issue: Exploitability Not Decreasing
**Likely Cause:** CFR not updating properly, or insufficient iterations

**Debug Steps:**
1. Run more iterations (try 5000+)
2. Check regret updates are happening
3. Verify reach probabilities are correct
4. Check if Metal GPU acceleration is working

---

### Issue: Illogical Strategies
**Likely Cause:** Hand bucketing incorrect, or payoff calculation wrong

**Debug Steps:**
1. Verify hand evaluation is correct (7-5-4-3-2 is nuts)
2. Check pre-draw classification matches expectations
3. Verify payoff calculation (lower hand wins in 2-7)
4. Ensure draw simulation is working correctly

---

### Issue: All Hands Fold
**Likely Cause:** Pot odds calculation or payoff signs reversed

**Debug Steps:**
1. Check `getPayoff()` returns correct signs
2. Verify pot size calculations
3. Ensure betting history is tracked correctly

## Advanced Usage

### Create Custom Scenarios

```swift
let customScenario = GameScenarios.TestScenario(
    name: "My Custom Test",
    description: "Test description...",
    oopHand: [
        Card(rank: .eight, suit: .spades),
        Card(rank: .six, suit: .diamonds),
        // ... 5 cards total
    ],
    ipHand: [
        Card(rank: .nine, suit: .hearts),
        // ... 5 cards total
    ],
    expectedBehavior: "What should happen...",
    validationRules: [
        .strategyShouldSumToOne,
        .exploitabilityShouldDecrease,
        .oopShouldDrawCards(count: 1, frequency: 0.8)
    ]
)

let result = GameScenarios.runScenario(customScenario, iterations: 1000)
```

### Extract Strategy Data

```swift
let result = GameScenarios.runScenario(scenario, iterations: 1000, verbose: false)

// Access strategy frequencies
let oopRaiseFreq = result.analysis.oopPreDrawStrategy["Raise"] ?? 0.0
let ipDrawOneFreq = result.analysis.ipDrawStrategy[1] ?? 0.0

// Access exploitability history
print("Final exploitability: \(result.finalExploitability)")
for (i, expl) in result.exploitabilityHistory.enumerated() {
    print("After \(i * 100) iterations: \(expl)")
}
```

## Tips for Effective Debugging

1. **Start Simple** - Run scenario 1 (nuts vs trash) first. If this fails, fundamentals are broken.

2. **Compare to Theory** - Know what GTO strategy should roughly look like for each scenario.

3. **Watch Convergence** - Exploitability should decrease steadily. Flat or increasing = problem.

4. **Increase Iterations** - 500-1000 might not be enough. Try 5000+ for better convergence.

5. **Check One Thing at a Time** - If multiple scenarios fail, focus on the simplest one first.

6. **Use Verbose Output** - The detailed strategy breakdowns reveal what the solver is thinking.

7. **Validate Assumptions** - Verify hand evaluations, classifications, and payoffs are correct.

## Support

If scenarios consistently fail or produce nonsensical output:

1. Check the main CFR implementation (`DrawPokerCFRSolver.swift`)
2. Verify hand evaluation (`Deuce7HandEvaluator.swift`)
3. Confirm action generation logic
4. Review regret update formulas
5. Test with longer iteration counts (10,000+)

The debug scenarios are designed to expose common CFR implementation issues. If all scenarios pass, your solver is likely working correctly!
