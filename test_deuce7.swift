import Foundation

// Quick test of 2-7 evaluator
print("Testing 2-7 Single Draw Hand Evaluator\n")

// Test 1: The Nuts
let nuts = [
    Card(rank: .seven, suit: .spades),
    Card(rank: .five, suit: .diamonds),
    Card(rank: .four, suit: .clubs),
    Card(rank: .three, suit: .hearts),
    Card(rank: .two, suit: .spades)
]
let nutsEval = Deuce7HandEvaluator.evaluate(nuts)
print("Test 1 - The Nuts (7-5-4-3-2):")
print("  Result: \(nutsEval.description)")
print("  Is Nuts: \(Deuce7HandEvaluator.isNuts(nuts))")
print("  Strength: \(String(format: "%.2f", Deuce7HandEvaluator.handStrength(nuts)))")

// Test 2: Pair (bad hand)
let pair = [
    Card(rank: .king, suit: .spades),
    Card(rank: .king, suit: .diamonds),
    Card(rank: .seven, suit: .clubs),
    Card(rank: .five, suit: .hearts),
    Card(rank: .two, suit: .spades)
]
let pairEval = Deuce7HandEvaluator.evaluate(pair)
print("\nTest 2 - Pair of Kings:")
print("  Result: \(pairEval.description)")
print("  Strength: \(String(format: "%.2f", Deuce7HandEvaluator.handStrength(pair)))")

// Test 3: Straight (very bad)
let straight = [
    Card(rank: .nine, suit: .spades),
    Card(rank: .eight, suit: .diamonds),
    Card(rank: .seven, suit: .clubs),
    Card(rank: .six, suit: .hearts),
    Card(rank: .five, suit: .spades)
]
let straightEval = Deuce7HandEvaluator.evaluate(straight)
print("\nTest 3 - Straight (9-8-7-6-5):")
print("  Result: \(straightEval.description)")
print("  Strength: \(String(format: "%.2f", Deuce7HandEvaluator.handStrength(straight)))")

// Test 4: Compare hands
print("\nTest 4 - Hand Comparison:")
let hand1 = nuts  // 7-low
let hand2 = [      // 8-low
    Card(rank: .eight, suit: .spades),
    Card(rank: .six, suit: .diamonds),
    Card(rank: .four, suit: .clubs),
    Card(rank: .three, suit: .hearts),
    Card(rank: .two, suit: .spades)
]
let eval1 = Deuce7HandEvaluator.evaluate(hand1)
let eval2 = Deuce7HandEvaluator.evaluate(hand2)
if eval1 > eval2 {
    print("  7-low beats 8-low ✓")
} else {
    print("  ERROR: 7-low should beat 8-low!")
}

print("\nAll tests complete!")
