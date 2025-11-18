# LLM-Friendly Poker Games Reference

## ⚠️ CRITICAL: Read This Before Implementing Any Poker Variant

This document provides detailed specifications for different poker games to help LLMs implement solvers correctly. Each game has precise rules, betting structures, and implementation considerations.

---

## 📚 Table of Contents

1. [Texas Hold'em](#texas-holdem)
2. [Pot Limit Omaha (PLO)](#pot-limit-omaha-plo)
3. [Short Deck Hold'em (6+ Hold'em)](#short-deck-holdem)
4. [Omaha Hi-Lo](#omaha-hi-lo)
5. [Seven Card Stud](#seven-card-stud)
6. [Razz](#razz)
7. [Toy Games (for testing)](#toy-games)
8. [Implementation Guide](#implementation-guide)

---

## Texas Hold'em

### Overview
The most popular poker variant. Two hole cards, five community cards, best five-card hand wins.

### Game Structure

```
Preflop:  [Hole1, Hole2] → Betting Round 1
Flop:     [Hole1, Hole2] + [Community1, Community2, Community3] → Betting Round 2
Turn:     [Hole1, Hole2] + [Comm1, Comm2, Comm3, Comm4] → Betting Round 3
River:    [Hole1, Hole2] + [Comm1, Comm2, Comm3, Comm4, Comm5] → Betting Round 4
Showdown: Best 5-card hand from 7 available cards
```

### Rules

**Hole Cards:**
- Each player receives 2 private cards
- Must use ANY combination of hole + community cards
- Can use 0, 1, or 2 hole cards

**Community Cards:**
- 5 total community cards
- Flop: 3 cards dealt simultaneously
- Turn: 1 card
- River: 1 card

**Hand Evaluation:**
```python
def evaluate_holdem_hand(hole_cards: List[Card], board: List[Card]) -> HandRank:
    # Choose best 5 cards from all 7 available
    all_cards = hole_cards + board  # 2 + 5 = 7 cards
    best_hand = max(combinations(all_cards, 5), key=rank_hand)
    return rank_hand(best_hand)
```

### Betting Structure

**No Limit Hold'em (NLHE):**
```
Blinds: Small Blind (SB), Big Blind (BB)
Min bet: BB
Max bet: All chips (all-in)
Min raise: Previous bet size

Example:
SB = $1, BB = $2
- Min raise preflop: $2 → $4 (double BB)
- Min raise after $10 bet: $10 → $20 (double previous)
```

**Limit Hold'em:**
```
Fixed bet sizes:
- Preflop/Flop: Small bet (= BB)
- Turn/River: Big bet (= 2×BB)
- Max raises: Usually 3-4 per round
```

**Pot Limit Hold'em:**
```
Min bet: BB
Max bet: Current pot size + call amount

Example with $100 pot, $20 bet to call:
Max raise = $100 (pot) + $20 (call) + $20 (match) = $140
```

### Implementation Data Structures

```swift
struct TexasHoldemGame {
    // Game state
    let deck: Deck                    // 52 cards
    var board: [Card]                 // 0-5 community cards
    var pot: Float
    var currentBet: Float
    
    // Players
    struct Player {
        var holeCards: [Card]         // Exactly 2
        var stack: Float
        var position: Position
        var hasActed: Bool
    }
    var players: [Player]
    
    // Betting round
    enum Street {
        case preflop
        case flop    // 3 community cards
        case turn    // 4th community card
        case river   // 5th community card
    }
    var currentStreet: Street
}
```

### Hand Ranks (High to Low)

```
1. Royal Flush:     A♠ K♠ Q♠ J♠ T♠
2. Straight Flush:  9♥ 8♥ 7♥ 6♥ 5♥
3. Four of a Kind:  8♣ 8♠ 8♥ 8♦ K♠
4. Full House:      J♠ J♣ J♥ 3♦ 3♣
5. Flush:           K♠ J♠ 9♠ 7♠ 4♠
6. Straight:        T♥ 9♣ 8♦ 7♠ 6♥
7. Three of a Kind: 7♣ 7♥ 7♠ A♦ K♣
8. Two Pair:        Q♥ Q♣ 5♠ 5♦ A♥
9. One Pair:        9♦ 9♠ A♣ K♥ Q♦
10. High Card:      A♠ K♣ Q♥ J♦ 8♠
```

### Equity Calculation

```python
def calculate_equity(hole1: List[Card], hole2: List[Card], board: List[Card]) -> float:
    """
    Calculate equity of hole1 vs hole2 given board
    
    If board incomplete:
        - Enumerate all possible runouts
        - Count wins/ties/losses
        - Equity = (wins + 0.5*ties) / total_runouts
    
    If board complete:
        - Just compare final hands
    """
    remaining_cards = [c for c in deck if c not in (hole1 + hole2 + board)]
    cards_needed = 5 - len(board)
    
    wins = ties = total = 0
    for runout in combinations(remaining_cards, cards_needed):
        final_board = board + list(runout)
        hand1 = evaluate_holdem_hand(hole1, final_board)
        hand2 = evaluate_holdem_hand(hole2, final_board)
        
        if hand1 > hand2:
            wins += 1
        elif hand1 == hand2:
            ties += 1
        total += 1
    
    return (wins + 0.5 * ties) / total
```

### Game Tree Size

```
Preflop:
- 52 choose 2 = 1,326 starting hands per player
- After dealing 2 hands: ~1.3M combos

Flop:
- 50 choose 3 = 19,600 possible flops
- Info sets: ~1-10 million (depending on betting)

Turn:
- 47 possible turn cards
- Info sets: ~10-100 million

River:
- 46 possible river cards
- Info sets: ~100M-1B

Total game tree nodes: ~10^18
Abstracted (bucketed): ~10^6 - 10^9
```

### Position Names

```
6-max (most common online):
BTN (Button) - Best position
CO (Cutoff) - 2nd best
HJ (Hijack) - Middle
LJ (Lojack) - Early
BB (Big Blind) - Worst (out of position)
SB (Small Blind) - 2nd worst

9-max (full ring):
BTN, CO, HJ, MP3, MP2, MP1, UTG+2, UTG+1, UTG
+ BB, SB
```

### Common Scenarios

**Heads-Up (2 players):**
```
SB acts first preflop, last postflop
BB acts last preflop, first postflop
```

**Single Raised Pot (SRP):**
```
One player raises preflop, 1-2 callers
Most common scenario
Pot size: 3-10 BB
```

**3-Bet Pot:**
```
Raise → Reraise (3-bet) → Call
Pot size: 10-30 BB
Example betting from wasm-postflop
```

---

## Pot Limit Omaha (PLO)

### Overview
Similar to Hold'em but with 4 hole cards. Must use exactly 2 hole cards + 3 community cards.

### Key Differences from Hold'em

**Hole Cards:**
```python
# Hold'em: 2 hole cards, use any combination
hole_cards = [Card, Card]
best_hand = best_of(all_combinations(hole_cards + board))

# PLO: 4 hole cards, must use exactly 2
hole_cards = [Card, Card, Card, Card]
# Must choose 2 from hole, 3 from board
for hole_combo in combinations(hole_cards, 2):
    for board_combo in combinations(board, 3):
        evaluate(hole_combo + board_combo)
```

**Example:**
```
Hole: A♠ A♣ K♥ 3♦
Board: A♥ K♠ Q♣ J♦ T♥

Hold'em: Can use A♠ A♣ A♥ K♥ K♠ (Full House)
PLO: Must use exactly 2 from hole, 3 from board
     Best: A♠ K♥ (from hole) + A♥ K♠ Q♣ (from board)
     = Two Pair, Aces and Kings (worse!)
```

### Betting Structure

**Pot Limit:**
```python
def max_bet(pot_size: float, bet_to_call: float) -> float:
    # Can bet up to pot + call amount + matching amount
    return pot_size + bet_to_call + bet_to_call

# Example:
# Pot = $100, bet = $50 to call
# Max raise = 100 + 50 + 50 = $200 total ($150 raise)
```

### Hand Evaluation

```python
def evaluate_plo_hand(hole_cards: List[Card], board: List[Card]) -> HandRank:
    assert len(hole_cards) == 4
    assert len(board) == 5
    
    best_hand = None
    best_rank = 0
    
    # Try all combinations of 2 from hole, 3 from board
    for hole_combo in combinations(hole_cards, 2):
        for board_combo in combinations(board, 3):
            hand = list(hole_combo) + list(board_combo)
            rank = rank_hand(hand)
            if rank > best_rank:
                best_rank = rank
                best_hand = hand
    
    return best_rank
```

### Starting Hand Strength

PLO starting hands are much closer in equity:

```
Hold'em:
AA vs 72o: ~88% vs ~12% (huge edge)

PLO:
AAKK vs 2345: ~67% vs ~33% (smaller edge)
Many more hands playable
More postflop play, less preflop dominance
```

### Common Mistakes (for LLMs to avoid!)

```python
# ❌ WRONG: Using 0, 1, 3, or 4 hole cards
def wrong_plo_eval(hole, board):
    all_cards = hole + board  # Can't do this!
    return best_5_card_hand(all_cards)

# ❌ WRONG: Using 1 hole + 4 board
hand = [hole[0]] + board  # Invalid!

# ✅ CORRECT: Exactly 2 hole + 3 board
for h in combinations(hole, 2):
    for b in combinations(board, 3):
        evaluate(h + b)
```

### Implementation Structure

```swift
struct PLOGame {
    struct Player {
        var holeCards: [Card]  // Exactly 4
        // ... rest same as Hold'em
    }
    
    // Same board structure as Hold'em
    var board: [Card]  // 0-5 cards
    
    // Different hand evaluation
    func evaluateHand(holeCards: [Card], board: [Card]) -> HandRank {
        var bestRank = HandRank.minimum
        
        // Must use exactly 2 from hole
        for holeCombo in holeCards.combinations(ofCount: 2) {
            // Must use exactly 3 from board
            for boardCombo in board.combinations(ofCount: 3) {
                let hand = holeCombo + boardCombo
                let rank = rankHand(hand)
                bestRank = max(bestRank, rank)
            }
        }
        
        return bestRank
    }
}
```

### Game Tree Size

```
Preflop:
- 52 choose 4 = 270,725 starting hands per player
- Much larger than Hold'em

Postflop:
- Similar board combinations
- But more hand interactions
- Abstraction even more critical
- Typical abstractions: 1000-10000 buckets per street
```

---

## Short Deck Hold'em (6+ Hold'em)

### Overview
Hold'em variant with cards 2-5 removed. Only 36 cards in deck (6 through Ace).

### Rule Changes

**Deck:**
```
Standard: 52 cards (2-A in 4 suits)
Short Deck: 36 cards (6-A in 4 suits)

Removed: All 2s, 3s, 4s, 5s
Remaining: 9 ranks × 4 suits = 36 cards
```

**Hand Ranking Changes:**
```
Flush > Full House (harder to make flush with fewer cards)

Short Deck rankings:
1. Royal Flush
2. Straight Flush
3. Four of a Kind
4. Flush           ← Moved up!
5. Full House      ← Moved down!
6. Straight
7. Three of a Kind
8. Two Pair
9. One Pair
10. High Card
```

**Ace in Straights:**
```
Ace can be high: T-J-Q-K-A
Ace can be low:  A-6-7-8-9 (wheel)
                 ↑ 6 is now lowest!
```

**Antes:**
```
Instead of blinds, often uses:
- Button posts ante
- Everyone posts ante
- Blind + ante structure

Common: Everyone pays 1 ante, button pays 2
```

### Equity Differences

```python
# Example equity shifts:

Standard Hold'em:
Flush draw (9 outs): ~36% by river
Straight draw (8 outs): ~32% by river

Short Deck:
Flush draw (5 outs): ~23% by river  # Fewer outs!
Straight draw (8 outs): ~38% by river  # Higher %!

Pairs make sets more often:
Standard: ~11.8% to flop a set
Short Deck: ~18.2% to flop a set  # Big difference!
```

### Implementation

```swift
struct ShortDeckGame {
    // Custom deck
    let deck: Deck = Deck(ranks: [.six, .seven, .eight, .nine, .ten,
                                  .jack, .queen, .king, .ace],
                         suits: [.spades, .hearts, .diamonds, .clubs])
    
    // Custom hand ranking
    func rankHand(_ cards: [Card]) -> HandRank {
        // Check for standard hands
        if isRoyalFlush(cards) { return .royalFlush }
        if isStraightFlush(cards) { return .straightFlush }
        if isFourOfKind(cards) { return .fourOfKind }
        if isFlush(cards) { return .flush }           // ← Above full house!
        if isFullHouse(cards) { return .fullHouse }   // ← Below flush!
        if isStraight(cards) { return .straight(handleAceLow: true) }
        // ... rest
    }
    
    // Special straight handling
    func isStraight(_ cards: [Card]) -> Bool {
        let ranks = cards.map { $0.rank }.sorted()
        
        // Normal straight
        if ranks.isConsecutive { return true }
        
        // Ace-low straight: A-6-7-8-9
        if ranks == [.six, .seven, .eight, .nine, .ace] {
            return true
        }
        
        return false
    }
}
```

### Strategy Differences

```
1. Made hands more valuable (draws weaker)
2. Sets very strong (easier to make, harder to beat)
3. Flush beats full house (remember this!)
4. More preflop all-ins (less room to play)
5. Position even more critical
```

---

## Omaha Hi-Lo (Omaha 8 or Better)

### Overview
Split pot game. Best high hand and best low hand (8 or better) split the pot.

### Low Hand Rules

**Qualification:**
```
Low hand must be "8 or better"
= All 5 cards must be 8 or lower
= No pairs, trips, quads (straights/flushes OK for low)

Valid low: A-2-3-4-5 (wheel, best low hand)
Valid low: 2-3-4-6-8
Invalid low: 2-3-4-6-9 (9 too high)
Invalid low: 2-2-3-4-5 (has pair)
```

**Best Low Hand:**
```
"Worst" high cards make best low
A-2-3-4-5 (wheel) = Best possible low
A-2-3-4-6 = 2nd best low
A-2-3-5-6 = 3rd best low
...
5-4-3-2-A = Best low (reading backwards)
```

**Reading Low Hands:**
```
Compare starting from highest card

7-5-4-3-A vs 7-6-4-3-2
 ↑           ↑
 5 < 6, so first hand is better low
```

### Scooping vs Quartering

```python
# Scooping (winning both high and low)
Player A: A♠ 2♠ K♥ Q♥
Player B: J♣ T♣ 9♦ 8♦
Board: A♥ 3♦ 4♣ 5♠ K♠

A has: High = AAK (two pair), Low = A-2-3-4-5 (wheel)
B has: High = A-5 straight, No low (no 8-or-better)
Result: A wins both high and low = SCOOP! (entire pot)

# Quartering (splitting one half)
Player A: A♠ 2♠ 3♣ 4♣
Player B: A♥ 2♥ 3♦ 4♦
Player C: K♠ K♥ Q♣ J♣
Board: 5♠ 6♥ 7♦ 8♠ K♦

A has: High = 8-high straight, Low = A-2-3-4-5
B has: High = 8-high straight, Low = A-2-3-4-5
C has: High = KKK (trips), No low
Result: C wins half (high), A and B split half (low quarter each)
```

### Hand Evaluation

```python
def evaluate_omaha_hilo(hole_cards: List[Card], board: List[Card]) -> Tuple[HandRank, Optional[LowRank]]:
    assert len(hole_cards) == 4
    assert len(board) == 5
    
    best_high = None
    best_low = None
    
    # Must use exactly 2 from hole, 3 from board
    for hole_combo in combinations(hole_cards, 2):
        for board_combo in combinations(board, 3):
            hand = list(hole_combo) + list(board_combo)
            
            # Evaluate high
            high_rank = rank_hand(hand)
            if best_high is None or high_rank > best_high:
                best_high = high_rank
            
            # Evaluate low
            if qualifies_for_low(hand):
                low_rank = rank_low_hand(hand)
                if best_low is None or low_rank < best_low:
                    best_low = low_rank
    
    return (best_high, best_low)

def qualifies_for_low(hand: List[Card]) -> bool:
    """Check if hand qualifies for low (8 or better)"""
    # All 5 cards must be 8 or lower (A counts as low)
    ranks = [card.rank_value_for_low() for card in hand]
    
    # Check all cards are 8 or below
    if max(ranks) > 8:
        return False
    
    # Check no pairs (must have 5 different ranks)
    if len(set(ranks)) < 5:
        return False
    
    return True

def rank_low_hand(hand: List[Card]) -> int:
    """Lower number = better low hand"""
    ranks = sorted([card.rank_value_for_low() for card in hand], reverse=True)
    
    # Read high to low: [8,7,6,5,4] -> 87654
    # Lower number is better
    return int(''.join(str(r) for r in ranks))
```

### Starting Hands

**Best Hands (can scoop):**
```
A-A-2-3 (double-suited)
A-2-3-4 (double-suited)
A-A-2-4 (double-suited)

These can make:
- Nut low
- Nut high (straight, flush, full house)
- SCOOP potential = very valuable
```

**Dangerous Hands (one-way only):**
```
K-K-Q-Q (no low potential, only high)
2-3-4-5 (low potential, weak high)
```

### Implementation Structure

```swift
struct OmahaHiLoGame {
    struct HandResult {
        let highHand: HandRank
        let lowHand: LowRank?  // nil if doesn't qualify
    }
    
    func evaluateHand(holeCards: [Card], board: [Card]) -> HandResult {
        var bestHigh = HandRank.minimum
        var bestLow: LowRank? = nil
        
        // Try all 2-hole + 3-board combinations
        for holeCombo in holeCards.combinations(ofCount: 2) {
            for boardCombo in board.combinations(ofCount: 3) {
                let hand = holeCombo + boardCombo
                
                // High hand
                let highRank = evaluateHighHand(hand)
                bestHigh = max(bestHigh, highRank)
                
                // Low hand (if qualifies)
                if let lowRank = evaluateLowHand(hand) {
                    if bestLow == nil || lowRank.isBetterThan(bestLow!) {
                        bestLow = lowRank
                    }
                }
            }
        }
        
        return HandResult(highHand: bestHigh, lowHand: bestLow)
    }
    
    func evaluateLowHand(_ cards: [Card]) -> LowRank? {
        // Check 8-or-better qualification
        let ranks = cards.map { $0.lowValue }
        
        guard ranks.max()! <= 8 else { return nil }  // Must be 8 or lower
        guard Set(ranks).count == 5 else { return nil }  // No pairs
        
        // Lower is better: A-2-3-4-5 = "54321" = best
        let sortedRanks = ranks.sorted(by: >)
        return LowRank(ranks: sortedRanks)
    }
}
```

### Pot Distribution

```python
def distribute_pot(high_winners: List[Player], low_winners: Optional[List[Player]], pot: float):
    """
    Distribute pot in Omaha Hi-Lo
    """
    if low_winners is None:
        # No qualifying low, high gets all
        high_share = pot / len(high_winners)
        for player in high_winners:
            player.win(high_share)
    else:
        # Split pot between high and low
        high_pot = pot / 2
        low_pot = pot / 2
        
        high_share = high_pot / len(high_winners)
        low_share = low_pot / len(low_winners)
        
        for player in high_winners:
            player.win(high_share)
        
        for player in low_winners:
            player.win(low_share)
```

---

## Toy Games (for Testing)

### Kuhn Poker

**Simplest possible poker game for testing CFR**

```python
class KuhnPoker:
    """
    3-card deck: King, Queen, Jack
    2 players, 1 card each
    Ante: 1 chip each (pot = 2)
    Actions: Check or Bet(1)
    
    Game tree:
    - Player 1 acts first
      - Check → Player 2 can Check (showdown) or Bet
        - Check → Showdown
        - Bet → Player 1 can Fold or Call
      - Bet → Player 2 can Fold or Call
    """
    
    def __init__(self):
        self.deck = ['K', 'Q', 'J']
        self.ante = 1
        
    def get_info_sets(self):
        """
        Total info sets: 12
        
        Player 1: 3 cards × 2 decision points = 6 info sets
        Player 2: 3 cards × 2 decision points = 6 info sets
        """
        return 12
    
    def get_actions(self):
        """2 actions: Check/Fold or Bet/Call"""
        return ['Check/Fold', 'Bet/Call']
    
    def get_payoffs(self, card1: str, card2: str, actions: List[str]) -> Tuple[float, float]:
        """
        Calculate payoffs for both players
        """
        card_rank = {'K': 3, 'Q': 2, 'J': 1}
        
        # Parse action history
        if actions == ['Check', 'Check']:
            # Showdown with ante only
            if card_rank[card1] > card_rank[card2]:
                return (1, -1)  # P1 wins ante
            else:
                return (-1, 1)  # P2 wins ante
        
        elif actions == ['Check', 'Bet', 'Fold']:
            return (1, -1)  # P2 folds, P1 wins ante
        
        elif actions == ['Check', 'Bet', 'Call']:
            # Showdown with larger pot
            if card_rank[card1] > card_rank[card2]:
                return (2, -2)  # P1 wins (ante + bet)
            else:
                return (-2, 2)
        
        elif actions == ['Bet', 'Fold']:
            return (1, -1)  # P2 folds
        
        elif actions == ['Bet', 'Call']:
            # Showdown
            if card_rank[card1] > card_rank[card2]:
                return (2, -2)
            else:
                return (-2, 2)
```

**Why Kuhn Poker?**
- Small enough to solve exactly
- Has all CFR features (information sets, mixed strategies, bluffing)
- Perfect for testing CFR implementation
- Known Nash equilibrium to verify against

**Nash Equilibrium:**
```
Player 1 with J: Check 100%, Bet 0%
Player 1 with Q: Check 100%, Bet 0% (or Bet 0-33%)
Player 1 with K: Bet 100%

Player 2 with J: Fold to bet 100%
Player 2 with Q: Call bet 100%
Player 2 with K: Call bet 100%, Bet when checked to 100%

Exploitability at Nash: 0
```

### Leduc Hold'em

**Slightly more complex toy game**

```python
class LeducHoldem:
    """
    6-card deck: 2 Jacks, 2 Queens, 2 Kings (suits don't matter)
    2 players, 1 private card each
    2 betting rounds (2 community cards dealt one at a time)
    Small betting round 1, large betting round 2
    """
    
    def __init__(self):
        self.deck = ['J', 'J', 'Q', 'Q', 'K', 'K']
        self.small_bet = 2
        self.large_bet = 4
        self.ante = 1
    
    def get_hand_strength(self, hole: str, board: str) -> int:
        """
        Pair > High card
        """
        if hole == board:
            return 2  # Pair
        else:
            return 1  # High card
    
    def get_info_sets(self):
        """
        Approximately 288 info sets
        Tractable for testing
        """
        return 288
```

**Why Leduc?**
- Still small but has multiple rounds
- Has real betting dynamics
- Hand strength changes over rounds
- Good test before full poker

---

## Implementation Guide

### Step 1: Choose Game Representation

```swift
protocol PokerGame {
    associatedtype GameState
    
    // Core game logic
    func dealCards() -> GameState
    func applyAction(_ action: Action, to state: GameState) -> GameState
    func isTerminal(_ state: GameState) -> Bool
    func getPayoffs(_ state: GameState) -> [Float]
    
    // For CFR
    func getInfoSet(_ state: GameState, player: Int) -> InfoSet
    func getAvailableActions(_ state: GameState) -> [Action]
    func getPlayer(_ state: GameState) -> Int
}
```

### Step 2: Hand Evaluation

```swift
// For LLMs: This is critical to get right!

enum HandRank: Comparable {
    case highCard(kickers: [Rank])
    case onePair(pair: Rank, kickers: [Rank])
    case twoPair(high: Rank, low: Rank, kicker: Rank)
    case threeOfKind(rank: Rank, kickers: [Rank])
    case straight(high: Rank)
    case flush(kickers: [Rank])
    case fullHouse(trips: Rank, pair: Rank)
    case fourOfKind(rank: Rank, kicker: Rank)
    case straightFlush(high: Rank)
    case royalFlush
}

func evaluateHand(_ cards: [Card]) -> HandRank {
    // 1. Check for flush
    let isFlush = cards.allSatisfy { $0.suit == cards[0].suit }
    
    // 2. Check for straight
    let ranks = cards.map { $0.rank }.sorted()
    let isStraight = ranks.isConsecutive || ranks == [.two, .three, .four, .five, .ace]
    
    // 3. Count ranks
    let rankCounts = Dictionary(grouping: cards, by: { $0.rank })
        .mapValues { $0.count }
    
    // 4. Classify hand
    if isStraight && isFlush {
        if ranks.last == .ace && ranks.first == .ten {
            return .royalFlush
        }
        return .straightFlush(high: ranks.last!)
    }
    
    if let fourRank = rankCounts.first(where: { $0.value == 4 })?.key {
        let kicker = rankCounts.first(where: { $0.value == 1 })!.key
        return .fourOfKind(rank: fourRank, kicker: kicker)
    }
    
    // ... continue for all hand types
}
```

### Step 3: Equity Calculation

```swift
func calculateEquity(hand1: [Card], hand2: [Card], board: [Card], 
                     game: PokerGame) -> Float {
    let remainingCards = deck.cards.filter { card in
        !hand1.contains(card) && 
        !hand2.contains(card) && 
        !board.contains(card)
    }
    
    let cardsNeeded = game.boardSize - board.count
    
    var wins = 0
    var total = 0
    
    for runout in remainingCards.combinations(ofCount: cardsNeeded) {
        let finalBoard = board + runout
        let rank1 = game.evaluateHand(hand1, board: finalBoard)
        let rank2 = game.evaluateHand(hand2, board: finalBoard)
        
        if rank1 > rank2 {
            wins += 1
        } else if rank1 == rank2 {
            wins += 0.5  // Tie
        }
        total += 1
    }
    
    return Float(wins) / Float(total)
}
```

### Step 4: Abstraction (Critical for Large Games!)

```swift
// For full poker, must abstract game tree

class CardAbstraction {
    // Group similar hands into buckets
    func getBucket(hand: [Card], board: [Card], street: Street) -> Int {
        // Calculate hand strength
        let strength = calculateHandStrength(hand, board)
        
        // Calculate potential (how hand can improve)
        let potential = calculatePotential(hand, board, street)
        
        // Map to bucket (e.g., 1000 buckets per street)
        return mapToBucket(strength, potential, numBuckets: 1000)
    }
}

class ActionAbstraction {
    // Limit betting options
    func getAbstractedActions(pot: Float, stack: Float) -> [Action] {
        return [
            .fold,
            .call,
            .raise(amount: pot * 0.5),   // Half pot
            .raise(amount: pot * 0.75),  // 3/4 pot
            .raise(amount: pot * 1.0),   // Pot
            .raise(amount: pot * 1.5),   // 1.5x pot
            .allIn(stack)
        ]
    }
}
```

### Step 5: Game-Specific CFR

```swift
class PokerCFRSolver<Game: PokerGame> {
    let game: Game
    let cardAbstraction: CardAbstraction
    let actionAbstraction: ActionAbstraction
    
    func solve(iterations: Int) {
        for i in 0..<iterations {
            // Sample game
            let initialState = game.dealCards()
            
            // Run CFR traversal
            for player in [0, 1] {
                cfr(state: initialState, 
                    player: player,
                    reachProbs: [1.0, 1.0])
            }
            
            // Update discount (for Discounted CFR)
            let t = Float(i)
            let discount = pow(t / (t + 1), 3.0)
            applyDiscount(discount)
        }
    }
    
    func cfr(state: Game.GameState, 
             player: Int,
             reachProbs: [Float]) -> [Float] {
        // Terminal node
        if game.isTerminal(state) {
            return game.getPayoffs(state)
        }
        
        // Chance node (card deals)
        if game.isChanceNode(state) {
            return handleChanceNode(state, player, reachProbs)
        }
        
        // Player decision node
        let currentPlayer = game.getPlayer(state)
        let infoSet = game.getInfoSet(state, player: currentPlayer)
        let actions = game.getAvailableActions(state)
        
        // Get strategy
        let strategy = getStrategy(infoSet, actions)
        
        // Recursive CFR
        var cfValues = [Float](repeating: 0, count: actions.count)
        for (i, action) in actions.enumerated() {
            let newState = game.applyAction(action, to: state)
            let newReachProbs = updateReachProbs(reachProbs, 
                                                 player: currentPlayer,
                                                 prob: strategy[i])
            let returns = cfr(state: newState, 
                            player: player,
                            reachProbs: newReachProbs)
            cfValues[i] = returns[player]
        }
        
        // Update regrets if this is our node
        if currentPlayer == player {
            updateRegrets(infoSet, cfValues, strategy, reachProbs[1 - player])
        }
        
        return cfValues
    }
}
```

---

## Critical LLM Reminders

### For Hold'em:
- [ ] Can use 0, 1, or 2 hole cards with board
- [ ] 5 community cards: 3 (flop) + 1 (turn) + 1 (river)
- [ ] No Limit = any bet size up to stack
- [ ] Game tree: ~10^18 nodes (needs abstraction)

### For PLO:
- [ ] MUST use exactly 2 from hole, 3 from board
- [ ] 4 hole cards (not 2!)
- [ ] Pot Limit = max bet is pot + call + call
- [ ] Hand evaluation is different (try all combos)

### For Short Deck:
- [ ] Only 36 cards (6-A, no 2-5)
- [ ] Flush > Full House
- [ ] Ace-low straight is A-6-7-8-9
- [ ] Sets more common

### For Omaha Hi-Lo:
- [ ] Two different rankings (high and low)
- [ ] Low must be 8-or-better to qualify
- [ ] Lower is better for low (A-2-3-4-5 is best)
- [ ] Can use different 2-card combos for high/low
- [ ] Pot splits if low qualifies

### For All Games:
- [ ] Use Discounted CFR (γ=3.0)
- [ ] Structure of Arrays layout
- [ ] Abstract large games
- [ ] Test with toy games first (Kuhn, Leduc)
- [ ] Verify hand evaluation against known results

---

## Testing Your Implementation

```python
def test_poker_game():
    """
    Comprehensive test suite
    """
    
    # 1. Hand evaluation tests
    assert evaluate_hand(royal_flush) == HandRank.RoyalFlush
    assert evaluate_hand(wheel) == HandRank.Straight(high=.five)
    
    # 2. Equity tests (known results)
    # AA vs KK preflop in Hold'em = ~82% vs ~18%
    equity = calculate_equity(['A♠', 'A♣'], ['K♠', 'K♣'], [])
    assert 0.80 < equity < 0.84
    
    # 3. Game tree tests
    game = TexasHoldem()
    assert game.getInfoSets() > 10**6  # Should be large
    
    # 4. CFR convergence test
    solver = CFRSolver(KuhnPoker())
    solver.solve(iterations=100000)
    exploitability = solver.computeExploitability()
    assert exploitability < 0.01  # Should converge to Nash
    
    # 5. Game-specific rules
    if isinstance(game, PLO):
        # Must use exactly 2 from hole
        hand = evaluate_plo(['A♠','A♣','K♥','Q♦'], 
                          ['A♥','K♠','Q♣','J♦','T♥'])
        # Should not be able to use 3 aces!
        
    if isinstance(game, ShortDeck):
        # Flush should beat full house
        assert HandRank.Flush > HandRank.FullHouse
```

---

## Quick Reference Table

| Game | Hole Cards | Board Cards | Hand Eval | Key Rule |
|------|-----------|-------------|-----------|----------|
| Hold'em | 2 | 5 (3+1+1) | Any 5 from 7 | Standard ranking |
| PLO | 4 | 5 (3+1+1) | 2 from hole + 3 from board | MUST use 2&3 |
| Short Deck | 2 | 5 (3+1+1) | Any 5 from 7 | Flush > Full House |
| Omaha Hi-Lo | 4 | 5 (3+1+1) | 2 from hole + 3 from board | Split pot, 8-or-better |
| Stud | 7 (3 down, 4 up) | 0 | Best 5 from 7 | No community cards |
| Kuhn | 1 | 0 | Higher wins | 3-card deck, toy game |
| Leduc | 1 | 2 (1+1) | Pair > high | 6-card deck, toy game |

---

**This reference should be consulted before implementing any poker variant!**
