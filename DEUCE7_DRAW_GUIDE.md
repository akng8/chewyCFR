# 2-7 Single Draw Solver - Complete Guide

## What We Built

A complete solver for **2-7 Single Draw Lowball** poker, one of the most interesting and skill-intensive poker variants.

## Game Rules - 2-7 Single Draw

### Objective
Make the **worst possible 5-card high hand**. In 2-7 lowball:
- **Straights and flushes COUNT AGAINST YOU** (make your hand worse)
- **Aces are HIGH only** (worst card, not best)
- **Best hand: 7-5-4-3-2** ("The Wheel" or "Perfect Seven")

### Hand Rankings (Worst to Best)
1. **Straight Flush** - Worst possible (e.g., A♠K♠Q♠J♠T♠)
2. **Four of a Kind** - Very bad
3. **Full House** - Very bad
4. **Flush** - All same suit, very bad
5. **Straight** - Five in a row, very bad
6. **Three of a Kind** - Bad
7. **Two Pair** - Bad
8. **One Pair** - Not great
9. **High Card** - **BEST!** (no pairs, straights, or flushes)

### Examples
- **7♠5♦4♣3♥2♠** - The nuts! (best possible hand)
- **8♣6♠4♦3♠2♥** - Excellent (8-low, no pair)
- **9♥7♦6♠4♣3♥** - Good (9-low, no pair)
- **K♠Q♦J♣T♥8♠** - Bad (high cards but no pair)
- **A♠A♥7♦5♣3♠** - Very bad (pair of Aces)
- **7♠6♠5♠4♠3♠** - Terrible (straight flush!)

## Components Implemented

### 1. Deuce7HandEvaluator (Sources/Core/Deuce7HandEvaluator.swift)

Complete hand evaluation for 2-7 lowball:
```swift
// Evaluate a 5-card hand
let hand = [Card(rank: .seven, suit: .spades),
            Card(rank: .five, suit: .diamonds),
            Card(rank: .four, suit: .clubs),
            Card(rank: .three, suit: .hearts),
            Card(rank: .two, suit: .spades)]

let eval = Deuce7HandEvaluator.evaluate(hand)
// Result: High Card: 7-5-4-3-2 (THE NUTS!)
```

**Key Functions:**
- `evaluate(_ cards: [Card]) -> EvaluatedHand` - Complete hand evaluation
- `optimalDraw(_ hand: [Card]) -> [Card]` - AI determines which cards to discard
- `handStrength(_ hand: [Card]) -> Double` - 0.0 (worst) to 1.0 (best)
- `isPremiumPat(_ hand: [Card]) -> Bool` - Check if 8-low or better
- `isNuts(_ hand: [Card]) -> Bool` - Check if 7-5-4-3-2

### 2. DrawPokerGameTree (Sources/Core/DrawPokerGameTree.swift)

Game tree for draw poker:
```
1. Pre-draw betting round (check/bet/raise/fold)
2. Draw phase (discard 0-3 cards, get replacements)
3. Post-draw betting round (check/bet/raise/fold)
4. Showdown (if both players remain)
```

**Key Functions:**
- `buildTree(oopHand:ipHand:)` - Build complete game tree
- `calculateEquity(hand1:hand2:)` - Hand vs hand equity
- `simulateDrawEquity(...)` - Monte Carlo simulation for draw equity

### 3. DrawPokerView (Sources/UI/DrawPokerView.swift)

Interactive UI for 2-7 Single Draw with **two modes**:

**Manual Mode Features:**
- **Hand Input**: Click cards to build 5-card hands
- **Discard Selection**: Mark up to 3 cards for discard
- **Hand Evaluation**: Live evaluation showing hand rank
- **Draw Recommendations**: AI suggests optimal draw
- **Equity Calculation**: Before and after draw equity
- **Random Hands**: Quick testing with random deals

**Range Mode Features:**
- **Range Selection**: Choose preset ranges or customize category weights
- **OOP/IP Ranges**: Configure different ranges for each position
- **Hand Sampling**: Deal random hands from weighted ranges
- **Category Sliders**: Adjust weights for 16 hand categories
- **Real-time Stats**: See combo counts and range percentages
- **CFR Solver**: Run Counterfactual Regret Minimization to find optimal strategies

### 4. Deuce7Range (Sources/Core/Deuce7Range.swift)

Range system for 2-7 lowball hands:

**Hand Categories:**
- 7-Low (Nuts tier) - e.g., 7-5-4-3-2
- 8-Low (Premium) - e.g., 8-6-4-3-2
- 9-Low (Good) - e.g., 9-7-6-4-2
- 10-Low through A-Low (Marginal to terrible)
- Made hands (pairs, two pair, trips, straights, flushes, etc.)

**Preset Ranges:**
```swift
Deuce7Range.tight      // Premium pats only (7-low, 8-low)
Deuce7Range.standard   // Good pats + some draws
Deuce7Range.wide       // All pats + many draws
Deuce7Range.drawing    // Primarily drawing hands
Deuce7Range.patOnly    // Only pat hands (no pairs/straights)
Deuce7Range.bluffing   // Trash hands for bluffing
```

### 5. Deuce7RangeSelector (Sources/UI/Deuce7RangeSelector.swift)

UI component for range selection:

**Features:**
- Preset dropdown (Tight, Standard, Wide, etc.)
- Category-by-category weight sliders (0-100%)
- Icons and colors for visual hand categories
- Live combo count and range percentage display
- Range summary view

### 6. DrawPokerCFRSolver (Sources/Core/DrawPokerCFRSolver.swift)

CFR (Counterfactual Regret Minimization) solver for 2-7 Single Draw:

**Hand Abstraction:**
- 31 hand buckets (from 2.6M possible hands)
- Buckets by strength: 7-low (premium/good), 8-low (premium/good), 9-low (strong/medium/weak), etc.
- Separate buckets for drawing hands: pairs, two pair, trips, straights, flushes

**Algorithm:**
- Implements vanilla CFR with regret matching
- Samples hands from configured ranges
- Trains over 10,000 iterations
- Outputs optimal betting strategies for each hand bucket

**Strategy Output:**
- Shows action frequencies for each info set
- Groups by hand bucket and betting history
- Exportable text format with percentages

### 7. Integration

The solver automatically switches to draw poker mode when you select 2-7 Single Draw from the game selection screen.

## How to Use

### Basic Usage

1. **Launch the UI:**
   ```bash
   .build/release/poker-solver --ui
   ```

2. **Select "2-7 Single Draw"** from the game selection screen

3. **Choose a Mode:**
   - **Manual Mode** (default): Build specific hands card-by-card
   - **Range Mode**: Work with hand ranges and sample from them

### Manual Mode

4. **Build Hands:**
   - Click empty card slots to select cards
   - Build a 5-card hand for OOP (Out of Position)
   - Build a 5-card hand for IP (In Position)
   - Or click "Deal Random Hands"

5. **Mark Discards:**
   - Click the "Keep/Discard" buttons under each card
   - Can discard 0-3 cards (draw 0-3 replacements)
   - Red border shows discarded cards

6. **Analyze:**
   - See hand evaluations for both players
   - See recommended draw (AI suggestion)
   - Click "Analyze Draw" for equity calculations

### Range Mode

4. **Configure Ranges:**
   - Toggle "Range Mode" switch in the header
   - Select preset ranges from dropdown (Tight, Standard, Wide, etc.)
   - Or customize category weights using sliders
   - Configure separate ranges for OOP and IP

5. **Deal from Ranges:**
   - Click "Deal Hands from Ranges"
   - System samples random hands matching your range specifications
   - View dealt hands below the range selectors

6. **Solve or Analyze:**
   - Click "Solve with CFR" to run the solver and find optimal strategies
   - Or click "Deal Hands from Ranges" then "Analyze Draw" for specific hand equity
   - Re-deal multiple times to test different scenarios

### Example Session (Manual Mode)

```
OOP Hand: K♠ 7♦ 5♣ 3♥ 2♠
Evaluation: High Card: K-7-5-3-2
Recommendation: Draw 1 card (the King)

IP Hand: 9♥ 8♦ 7♣ 6♠ 4♥
Evaluation: Straight: 9-8-7-6-4 (BAD!)
Recommendation: Draw 2 cards (to break the straight)

Current Equity: OOP 65% vs IP 35%
After Draw: OOP 58% vs IP 42% (if both take recommended draws)
```

### Example Session (Range Mode)

```
1. Enable Range Mode toggle

2. Configure OOP Range:
   - Select "Tight" preset
   - Range includes: 7-Low (100%), 8-Low (100%), 9-Low (50%)
   - Total: ~850 combos, 0.33% of all hands

3. Configure IP Range:
   - Select "Wide" preset
   - Range includes: 7-Low through 10-Low (100%), plus some drawing hands
   - Total: ~12,400 combos, 4.77% of all hands

4. Click "Deal Hands from Ranges"
   - OOP dealt: 8♣ 6♠ 4♦ 3♠ 2♥ (8-low, premium pat)
   - IP dealt: 10♠ 7♦ 6♣ 4♥ 2♠ (10-low, marginal pat)

5. Analyze Draw
   - Current Equity: OOP 100% (better pat)
   - Both players would stand pat with these hands
```

## Strategy Concepts

### Pat Hands (Standing Pat = Draw 0)
- **7-low (7-5-4-3-2)** - Always stand pat (THE NUTS)
- **8-low (8-6-4-3-2, etc.)** - Usually stand pat
- **9-low (9-7-6-4-2, etc.)** - Sometimes stand pat, sometimes draw 1
- **10-low or worse** - Usually draw

### Draw Strategy
- **No pair, one high card (K-7-5-3-2)** → Draw 1 (the King)
- **No pair, two high cards (K-Q-7-5-2)** → Draw 2 (K and Q)
- **One pair** → Draw 2 (break the pair)
- **Two pair or trips** → Draw 3 (start fresh)
- **Straight or flush** → Draw 2-3 (break it!)

### Betting Strategy
- **Premium pats (7-low, 8-low)** → Bet/raise aggressively
- **Marginal pats (9-low, weak 10-low)** → Mixed strategy
- **Drawing hands** → Check/call or bluff
- **Trash hands** → Fold to aggression

## Advanced Features

### Monte Carlo Simulation

The draw equity calculator runs 10,000 simulations:
```swift
let equity = tree.simulateDrawEquity(
    hand: oopHand,
    discards: Array(oopDiscards),
    opponentHand: ipHand,
    opponentDiscards: Array(ipDiscards),
    simulations: 10000
)
```

Each simulation:
1. Removes discarded cards from both hands
2. Randomly deals replacement cards from remaining deck
3. Evaluates final 5-card hands
4. Determines winner
5. Aggregates results → equity percentage

### Draw Combinations

For each hand, we analyze:
- **Stand pat** (0 cards)
- **1-card draws** (5 choices: discard any single card)
- **2-card draws** (usually the two highest cards)
- **3-card draws** (usually the three highest cards)

## Testing

### Unit Tests
```bash
# Run all tests including 2-7 evaluator tests
.build/release/poker-solver --test
```

### Benchmark
```bash
# Benchmark the solver
.build/release/poker-solver --benchmark
```

### Manual Testing Examples

**Test 1: Nuts vs Drawing Hand**
```
OOP: 7♠ 5♦ 4♣ 3♥ 2♠ (stand pat)
IP:  K♠ Q♦ J♣ 8♥ 6♠ (draw 3)
Expected: OOP ~85%
```

**Test 2: Pat vs Pat**
```
OOP: 8♣ 6♠ 4♦ 3♠ 2♥ (stand pat, 8-low)
IP:  9♥ 7♦ 5♣ 4♥ 2♠ (stand pat, 9-low)
Expected: OOP 100% (better pat hand)
```

**Test 3: Both Drawing**
```
OOP: K♠ 7♦ 5♣ 3♥ 2♠ (draw 1)
IP:  Q♥ 8♦ 6♣ 4♠ 2♥ (draw 1)
Expected: ~50/50 after draws
```

## Next Steps for Full Solver

To build a complete CFR solver for 2-7 Single Draw:

1. **Abstraction System**
   - Group similar hands (all 8-lows together, etc.)
   - Reduce from C(52,5) = 2,598,960 hands to ~100 buckets

2. **Action Abstraction**
   - Pre-draw: Check, Bet 0.5x, Bet 1x
   - Draw: Stand pat, Draw 1, Draw 2, Draw 3
   - Post-draw: Check, Bet 0.5x, Bet 1x

3. **Info Set Structure**
   ```
   InfoSet = (hand_bucket, draw_count, betting_history)
   ```

4. **CFR Iterations**
   - Sample random hands for both players
   - Traverse game tree
   - Update regrets for each info set
   - Converge to Nash equilibrium

5. **Strategy Output**
   - Pat frequencies by hand strength
   - Draw frequencies (0/1/2/3 cards) by hand
   - Betting frequencies by situation
   - Bluff-to-value ratios

## Architecture

```
DrawPokerGameTree
├── Pre-draw betting
│   ├── Check → Draw phase
│   ├── Bet → {Call/Raise/Fold}
│   └── Raise → {Call/Re-raise/Fold}
├── Draw phase
│   ├── OOP draws (0-3 cards)
│   ├── IP draws (0-3 cards)
│   └── Simulate replacements
└── Post-draw betting
    ├── Check → Showdown
    ├── Bet → {Call/Raise/Fold}
    └── Raise → {Call/Re-raise/Fold}
```

## References

- **2-7 Lowball Rules**: https://www.pokerstars.com/poker/games/2-7-single-draw/
- **Strategy Articles**: 2+2 poker forums, lowball section
- **Hand Rankings**: Opposite of traditional poker
- **Draw Strategy**: Based on pat hand frequency and equity

## Tips for New Players

1. **Remember the goal**: Make the WORST high hand
2. **Straights and flushes hurt you!**
3. **Aces are always high (worst card)**
4. **7-5-4-3-2 is the nuts**
5. **8-6-4-3-2 is excellent**
6. **9-7-6-4-2 is good**
7. **Pairs are bad!**
8. **Don't be afraid to stand pat with 8-low or better**
9. **Drawing is often correct with marginal hands**
10. **Position matters - IP has huge advantage after seeing OOP's draw**

---

**Built with Metal, Swift, and SwiftUI**
**Includes full 2-7 lowball hand evaluation**
**Monte Carlo draw equity simulation**
**Interactive draw poker interface**
