# Poker Engine Implementation Guide

## ⚠️ CRITICAL: Integration with Our Metal Solver

This document integrates the **poker_engine_llm_spec** with our Metal GPU solver. Read this before implementing any poker variant in the Metal solver.

---

## 📚 Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Game State Management](#game-state-management)
3. [Information Sets for CFR](#information-sets-for-cfr)
4. [Hand Evaluators](#hand-evaluators)
5. [Metal GPU Implementation](#metal-gpu-implementation)
6. [Integration Checklist](#integration-checklist)

---

## Architecture Overview

### Three-Layer Architecture

```
┌─────────────────────────────────────────────┐
│  Game Logic Layer (Swift)                   │
│  - State transitions                        │
│  - Action validation                        │
│  - Information set construction             │
└─────────────────────────────────────────────┘
              ↓
┌─────────────────────────────────────────────┐
│  CFR Solver Layer (Swift + Metal)           │
│  - Strategy computation (GPU)               │
│  - Regret updates (GPU)                     │
│  - Game tree traversal (CPU)                │
└─────────────────────────────────────────────┘
              ↓
┌─────────────────────────────────────────────┐
│  Hand Evaluation Layer (Metal GPU)          │
│  - Parallel equity calculation              │
│  - Hand ranking (GPU kernels)               │
│  - Range vs range (massively parallel)      │
└─────────────────────────────────────────────┘
```

---

## Game State Management

### Universal Game State (Swift Implementation)

```swift
/// Base protocol for all poker variants
protocol PokerGameState {
    var variant: PokerVariant { get }
    var bettingStructure: BettingStructure { get }
    var players: [Player] { get set }
    var pot: Float { get set }
    var isHandOver: Bool { get }
    
    func getLegalActions(for playerId: Int) -> [Action]
    func applyAction(_ action: Action) -> Self
    func getWinners() -> [Int]?
}

/// Poker variant enum
enum PokerVariant: String, Codable {
    case nlh = "NLH"                    // No-Limit Hold'em
    case plo = "PLO"                    // Pot-Limit Omaha
    case draw27 = "27_SINGLE_DRAW"      // 2-7 Single Draw
    case draw5High = "5CD_HIGH"         // 5-Card Draw High
    case shortDeck = "SHORT_DECK"       // Short Deck Hold'em
    case omahaHiLo = "OMAHA_HILO"      // Omaha Hi-Lo
}

/// Betting structure
enum BettingStructure: String, Codable {
    case noLimit = "no_limit"
    case potLimit = "pot_limit"
    case fixedLimit = "fixed_limit"
}

/// Card representation
struct Card: Codable, Hashable {
    let rank: Rank
    let suit: Suit
    
    enum Rank: String, Codable, CaseIterable {
        case two = "2", three = "3", four = "4", five = "5"
        case six = "6", seven = "7", eight = "8", nine = "9"
        case ten = "T", jack = "J", queen = "Q", king = "K", ace = "A"
        
        var value: Int {
            switch self {
            case .two: return 0
            case .three: return 1
            case .four: return 2
            case .five: return 3
            case .six: return 4
            case .seven: return 5
            case .eight: return 6
            case .nine: return 7
            case .ten: return 8
            case .jack: return 9
            case .queen: return 10
            case .king: return 11
            case .ace: return 12
            }
        }
    }
    
    enum Suit: String, Codable, CaseIterable {
        case clubs = "c"
        case diamonds = "d"
        case hearts = "h"
        case spades = "s"
    }
    
    /// Convert to integer 0-51 for GPU processing
    var cardId: Int {
        return rank.value + suit.rawValue.first!.asciiValue! * 13
    }
    
    init(rank: Rank, suit: Suit) {
        self.rank = rank
        self.suit = suit
    }
    
    init(cardId: Int) {
        let rankValue = cardId % 13
        let suitValue = cardId / 13
        self.rank = Rank.allCases[rankValue]
        self.suit = Suit.allCases[suitValue]
    }
}

/// Player state
struct Player: Codable {
    let playerId: Int
    let seatIndex: Int
    var stack: Float
    var hasFolded: Bool
    var isAllIn: Bool
    var holeCards: [Card]
    var totalInvestedThisHand: Float
    
    init(playerId: Int, seatIndex: Int, stack: Float) {
        self.playerId = playerId
        self.seatIndex = seatIndex
        self.stack = stack
        self.hasFolded = false
        self.isAllIn = false
        self.holeCards = []
        self.totalInvestedThisHand = 0
    }
}

/// Action representation
enum Action: Codable {
    case fold
    case check
    case call
    case bet(amount: Float)
    case raise(amount: Float)
    case allIn(amount: Float)
    case postBlind(amount: Float)
    case postAnte(amount: Float)
    case discard(cards: [Card])
    
    var actionType: String {
        switch self {
        case .fold: return "fold"
        case .check: return "check"
        case .call: return "call"
        case .bet: return "bet"
        case .raise: return "raise"
        case .allIn: return "all_in"
        case .postBlind: return "post_blind"
        case .postAnte: return "post_ante"
        case .discard: return "discard"
        }
    }
    
    var amount: Float? {
        switch self {
        case .bet(let amt), .raise(let amt), .allIn(let amt),
             .postBlind(let amt), .postAnte(let amt):
            return amt
        default:
            return nil
        }
    }
}
```

### Texas Hold'em Implementation

```swift
struct TexasHoldemState: PokerGameState {
    let variant = PokerVariant.nlh
    let bettingStructure: BettingStructure
    
    var players: [Player]
    var pot: Float
    var sidePots: [SidePot]
    
    // Hold'em specific
    var communityCards: [Card]
    var street: Street?
    var buttonIndex: Int
    var smallBlind: Float
    var bigBlind: Float
    var ante: Float
    
    var currentPlayerIndex: Int
    var currentBetToCall: Float
    var minRaiseAmount: Float
    var bettingRoundActions: [ActionRecord]
    var allActions: [ActionRecord]
    
    var deck: Deck
    var isHandOver: Bool
    
    enum Street: String, Codable {
        case preflop, flop, turn, river
    }
    
    struct ActionRecord: Codable {
        let playerId: Int
        let action: Action
        let street: Street
        let timestamp: Date
    }
    
    struct SidePot: Codable {
        let amount: Float
        let eligiblePlayers: [Int]
    }
    
    // MARK: - State Transitions
    
    mutating func applyAction(_ action: Action) -> TexasHoldemState {
        var newState = self
        let player = players[currentPlayerIndex]
        
        switch action {
        case .fold:
            newState.players[currentPlayerIndex].hasFolded = true
            
        case .check:
            break // No state change except advancing player
            
        case .call:
            let callAmount = min(currentBetToCall, player.stack)
            newState.players[currentPlayerIndex].stack -= callAmount
            newState.players[currentPlayerIndex].totalInvestedThisHand += callAmount
            newState.pot += callAmount
            
        case .bet(let amount), .raise(let amount):
            newState.players[currentPlayerIndex].stack -= amount
            newState.players[currentPlayerIndex].totalInvestedThisHand += amount
            newState.pot += amount
            newState.currentBetToCall = amount
            newState.minRaiseAmount = amount
            
        case .allIn(let amount):
            newState.players[currentPlayerIndex].stack = 0
            newState.players[currentPlayerIndex].isAllIn = true
            newState.players[currentPlayerIndex].totalInvestedThisHand += amount
            newState.pot += amount
            
        default:
            break
        }
        
        // Record action
        if let currentStreet = street {
            newState.allActions.append(ActionRecord(
                playerId: player.playerId,
                action: action,
                street: currentStreet,
                timestamp: Date()
            ))
        }
        
        // Advance to next player or next street
        newState = newState.advanceToNextPlayer()
        
        return newState
    }
    
    mutating func advanceToNextPlayer() -> TexasHoldemState {
        var newState = self
        
        // Find next active player
        repeat {
            newState.currentPlayerIndex = (currentPlayerIndex + 1) % players.count
        } while players[newState.currentPlayerIndex].hasFolded || 
                players[newState.currentPlayerIndex].isAllIn
        
        // Check if betting round is complete
        if newState.isBettingRoundComplete() {
            newState = newState.advanceStreet()
        }
        
        return newState
    }
    
    func isBettingRoundComplete() -> Bool {
        let activePlayers = players.filter { !$0.hasFolded && !$0.isAllIn }
        
        // Need at least 2 active players to continue
        guard activePlayers.count >= 2 else { return true }
        
        // Check if all active players have matched the current bet
        let allMatched = activePlayers.allSatisfy { player in
            player.totalInvestedThisHand >= currentBetToCall
        }
        
        return allMatched && !bettingRoundActions.isEmpty
    }
    
    mutating func advanceStreet() -> TexasHoldemState {
        var newState = self
        
        guard let currentStreet = street else {
            // Deal initial cards and start preflop
            newState = newState.dealInitialCards()
            newState.street = .preflop
            return newState
        }
        
        // Deal community cards and advance street
        switch currentStreet {
        case .preflop:
            // Deal flop (3 cards)
            newState.communityCards.append(contentsOf: deck.draw(3))
            newState.street = .flop
            
        case .flop:
            // Deal turn (1 card)
            newState.communityCards.append(deck.draw(1)[0])
            newState.street = .turn
            
        case .turn:
            // Deal river (1 card)
            newState.communityCards.append(deck.draw(1)[0])
            newState.street = .river
            
        case .river:
            // Hand is over, determine winners
            newState.isHandOver = true
        }
        
        // Reset betting round state
        newState.currentBetToCall = 0
        newState.minRaiseAmount = bigBlind
        newState.bettingRoundActions = []
        newState.currentPlayerIndex = (buttonIndex + 1) % players.count
        
        return newState
    }
    
    mutating func dealInitialCards() -> TexasHoldemState {
        var newState = self
        
        // Deal 2 cards to each player
        for i in 0..<players.count {
            newState.players[i].holeCards = deck.draw(2)
        }
        
        return newState
    }
    
    // MARK: - Legal Actions
    
    func getLegalActions(for playerId: Int) -> [Action] {
        guard let player = players.first(where: { $0.playerId == playerId }) else {
            return []
        }
        
        guard !player.hasFolded && !player.isAllIn else {
            return []
        }
        
        var actions: [Action] = []
        
        // Can always fold if there's a bet to call
        if currentBetToCall > 0 {
            actions.append(.fold)
        }
        
        // Check if can check
        if currentBetToCall == 0 || player.totalInvestedThisHand >= currentBetToCall {
            actions.append(.check)
        }
        
        // Call
        if currentBetToCall > player.totalInvestedThisHand {
            actions.append(.call)
        }
        
        // Bet/Raise
        let minBet = currentBetToCall == 0 ? bigBlind : currentBetToCall + minRaiseAmount
        
        if player.stack >= minBet {
            if bettingStructure == .noLimit {
                // No-limit: can bet any amount from minBet to stack
                actions.append(.bet(amount: minBet))
                actions.append(.bet(amount: pot)) // Pot-sized bet
                actions.append(.raise(amount: player.stack)) // All-in
            } else if bettingStructure == .potLimit {
                // Pot-limit: max bet = pot + call amount + call amount
                let maxRaise = pot + currentBetToCall + currentBetToCall
                actions.append(.bet(amount: min(maxRaise, player.stack)))
            }
        }
        
        // All-in (always available if have chips)
        if player.stack > 0 {
            actions.append(.allIn(amount: player.stack))
        }
        
        return actions
    }
    
    // MARK: - Winners Determination
    
    func getWinners() -> [Int]? {
        guard isHandOver else { return nil }
        
        let activePlayers = players.filter { !$0.hasFolded }
        
        // If only one player left, they win
        if activePlayers.count == 1 {
            return [activePlayers[0].playerId]
        }
        
        // Evaluate hands and find best
        var bestHand: HandRank?
        var winners: [Int] = []
        
        for player in activePlayers {
            let handRank = evaluateHand(player.holeCards, board: communityCards)
            
            if bestHand == nil || handRank > bestHand! {
                bestHand = handRank
                winners = [player.playerId]
            } else if handRank == bestHand {
                winners.append(player.playerId)
            }
        }
        
        return winners
    }
}

// MARK: - Deck Management

struct Deck {
    private var cards: [Card]
    
    init() {
        cards = []
        for suit in Card.Suit.allCases {
            for rank in Card.Rank.allCases {
                cards.append(Card(rank: rank, suit: suit))
            }
        }
        cards.shuffle()
    }
    
    mutating func draw(_ count: Int) -> [Card] {
        let drawn = Array(cards.prefix(count))
        cards.removeFirst(count)
        return drawn
    }
    
    func remaining() -> Int {
        return cards.count
    }
}
```

---

## Information Sets for CFR

### Information Set Construction

```swift
/// Information set - what a player knows
struct InfoSet: Hashable, Codable {
    let variant: PokerVariant
    let playerId: Int
    let position: String
    
    // Observable game state
    let street: String?
    let stackSelf: Float
    let stacksOthers: [Float]
    let pot: Float
    let toCall: Float
    
    // Cards
    let holeCards: [Card]
    let communityCards: [Card]
    
    // Betting history (abstracted)
    let bettingHistory: [BettingAction]
    
    // Legal actions
    let legalActions: [String]
    let minRaiseAmount: Float?
    let maxRaiseAmount: Float?
    
    // Draw game specific
    let drawInfo: DrawInfo?
    
    struct BettingAction: Codable, Hashable {
        let street: String
        let position: String
        let actionType: String
        let amount: Float?
    }
    
    struct DrawInfo: Codable, Hashable {
        let ownDiscardCount: Int?
        let opponentDiscardCounts: [Int]?
    }
    
    /// Create info set from game state for specific player
    static func from(state: TexasHoldemState, playerId: Int) -> InfoSet {
        guard let player = state.players.first(where: { $0.playerId == playerId }) else {
            fatalError("Player not found")
        }
        
        let otherPlayers = state.players.filter { $0.playerId != playerId }
        let stacksOthers = otherPlayers.map { $0.stack }
        
        // Abstract betting history
        let bettingHistory = state.allActions.map { record in
            BettingAction(
                street: record.street.rawValue,
                position: positionString(seatIndex: record.playerId, 
                                       buttonIndex: state.buttonIndex,
                                       totalPlayers: state.players.count),
                actionType: record.action.actionType,
                amount: record.action.amount
            )
        }
        
        let legalActions = state.getLegalActions(for: playerId).map { $0.actionType }
        
        return InfoSet(
            variant: state.variant,
            playerId: playerId,
            position: positionString(seatIndex: player.seatIndex,
                                   buttonIndex: state.buttonIndex,
                                   totalPlayers: state.players.count),
            street: state.street?.rawValue,
            stackSelf: player.stack,
            stacksOthers: stacksOthers,
            pot: state.pot,
            toCall: state.currentBetToCall - player.totalInvestedThisHand,
            holeCards: player.holeCards,
            communityCards: state.communityCards,
            bettingHistory: bettingHistory,
            legalActions: legalActions,
            minRaiseAmount: state.minRaiseAmount,
            maxRaiseAmount: player.stack,
            drawInfo: nil
        )
    }
    
    /// Get abstracted info set (for bucketing)
    func getAbstractedInfoSet(bucketer: CardAbstraction) -> AbstractedInfoSet {
        let bucket = bucketer.getBucket(
            holeCards: holeCards,
            communityCards: communityCards,
            street: street ?? "preflop"
        )
        
        return AbstractedInfoSet(
            bucket: bucket,
            position: position,
            pot: pot,
            toCall: toCall,
            bettingHistory: bettingHistory
        )
    }
}

struct AbstractedInfoSet: Hashable {
    let bucket: Int  // Hand strength bucket
    let position: String
    let pot: Float
    let toCall: Float
    let bettingHistory: [InfoSet.BettingAction]
}

func positionString(seatIndex: Int, buttonIndex: Int, totalPlayers: Int) -> String {
    let relativePosition = (seatIndex - buttonIndex + totalPlayers) % totalPlayers
    
    if totalPlayers == 2 {
        return relativePosition == 0 ? "BTN" : "BB"
    }
    
    switch relativePosition {
    case 0: return "BTN"
    case 1: return "SB"
    case 2: return "BB"
    case 3: return totalPlayers > 6 ? "UTG" : "CO"
    case 4: return "CO"
    default: return "MP"
    }
}
```

---

## Hand Evaluators

### Metal GPU Hand Evaluation

```metal
// Poker hand evaluation on GPU

#include <metal_stdlib>
using namespace metal;

// Hand rank categories
constant int ROYAL_FLUSH = 9;
constant int STRAIGHT_FLUSH = 8;
constant int FOUR_OF_KIND = 7;
constant int FULL_HOUSE = 6;
constant int FLUSH = 5;
constant int STRAIGHT = 4;
constant int THREE_OF_KIND = 3;
constant int TWO_PAIR = 2;
constant int ONE_PAIR = 1;
constant int HIGH_CARD = 0;

// Card encoding: rank (0-12) + suit*13
// So card_id % 13 = rank, card_id / 13 = suit

struct HandRank {
    int category;
    int kickers[5];  // Tiebreakers in descending order
};

// Check if 5 cards form a flush
bool is_flush(thread const int* cards, int count) {
    if (count < 5) return false;
    
    int suit = cards[0] / 13;
    for (int i = 1; i < count; i++) {
        if (cards[i] / 13 != suit) return false;
    }
    return true;
}

// Check if ranks form a straight
bool is_straight(thread const int* ranks, int count) {
    if (count < 5) return false;
    
    // Check for wheel (A-2-3-4-5)
    if (ranks[0] == 0 && ranks[1] == 1 && ranks[2] == 2 && 
        ranks[3] == 3 && ranks[4] == 12) {
        return true;
    }
    
    // Check consecutive
    for (int i = 1; i < 5; i++) {
        if (ranks[i] != ranks[i-1] + 1) return false;
    }
    return true;
}

// Evaluate 5-card hand
HandRank evaluate_5_card_hand(thread const int* cards) {
    HandRank result;
    
    // Extract ranks and sort
    int ranks[5];
    for (int i = 0; i < 5; i++) {
        ranks[i] = cards[i] % 13;
    }
    
    // Bubble sort ranks
    for (int i = 0; i < 4; i++) {
        for (int j = 0; j < 4 - i; j++) {
            if (ranks[j] > ranks[j+1]) {
                int temp = ranks[j];
                ranks[j] = ranks[j+1];
                ranks[j+1] = temp;
            }
        }
    }
    
    bool flush = is_flush(cards, 5);
    bool straight = is_straight(ranks, 5);
    
    // Count rank frequencies
    int counts[13] = {0};
    for (int i = 0; i < 5; i++) {
        counts[ranks[i]]++;
    }
    
    // Find patterns
    int quads = -1, trips = -1, pairs[2] = {-1, -1};
    int pair_count = 0;
    
    for (int r = 12; r >= 0; r--) {
        if (counts[r] == 4) quads = r;
        else if (counts[r] == 3) trips = r;
        else if (counts[r] == 2 && pair_count < 2) {
            pairs[pair_count++] = r;
        }
    }
    
    // Classify hand
    if (straight && flush && ranks[4] == 12) {
        result.category = ROYAL_FLUSH;
        result.kickers[0] = 12;
    } else if (straight && flush) {
        result.category = STRAIGHT_FLUSH;
        result.kickers[0] = ranks[4];
    } else if (quads >= 0) {
        result.category = FOUR_OF_KIND;
        result.kickers[0] = quads;
        // Find kicker
        for (int i = 4; i >= 0; i--) {
            if (ranks[i] != quads) {
                result.kickers[1] = ranks[i];
                break;
            }
        }
    } else if (trips >= 0 && pairs[0] >= 0) {
        result.category = FULL_HOUSE;
        result.kickers[0] = trips;
        result.kickers[1] = pairs[0];
    } else if (flush) {
        result.category = FLUSH;
        for (int i = 0; i < 5; i++) {
            result.kickers[i] = ranks[4-i];
        }
    } else if (straight) {
        result.category = STRAIGHT;
        result.kickers[0] = ranks[4];
    } else if (trips >= 0) {
        result.category = THREE_OF_KIND;
        result.kickers[0] = trips;
        int k = 1;
        for (int i = 4; i >= 0 && k < 3; i--) {
            if (ranks[i] != trips) {
                result.kickers[k++] = ranks[i];
            }
        }
    } else if (pairs[0] >= 0 && pairs[1] >= 0) {
        result.category = TWO_PAIR;
        result.kickers[0] = max(pairs[0], pairs[1]);
        result.kickers[1] = min(pairs[0], pairs[1]);
        // Find kicker
        for (int i = 4; i >= 0; i--) {
            if (ranks[i] != pairs[0] && ranks[i] != pairs[1]) {
                result.kickers[2] = ranks[i];
                break;
            }
        }
    } else if (pairs[0] >= 0) {
        result.category = ONE_PAIR;
        result.kickers[0] = pairs[0];
        int k = 1;
        for (int i = 4; i >= 0 && k < 4; i--) {
            if (ranks[i] != pairs[0]) {
                result.kickers[k++] = ranks[i];
            }
        }
    } else {
        result.category = HIGH_CARD;
        for (int i = 0; i < 5; i++) {
            result.kickers[i] = ranks[4-i];
        }
    }
    
    return result;
}

// Evaluate Texas Hold'em hand (2 hole + 5 board)
kernel void evaluate_holdem_hands(
    device const int* hole_cards [[buffer(0)]],     // 2 per hand
    device const int* board_cards [[buffer(1)]],    // 5 cards
    device HandRank* results [[buffer(2)]],
    uint hand_id [[thread_position_in_grid]]
) {
    // Get this hand's hole cards
    int hole[2];
    hole[0] = hole_cards[hand_id * 2];
    hole[1] = hole_cards[hand_id * 2 + 1];
    
    // Get board cards
    int board[5];
    for (int i = 0; i < 5; i++) {
        board[i] = board_cards[i];
    }
    
    // Try all C(7,5) = 21 combinations
    HandRank best_hand;
    best_hand.category = -1;
    
    int all_cards[7] = {hole[0], hole[1], board[0], board[1], 
                        board[2], board[3], board[4]};
    
    // Enumerate all 5-card combinations from 7
    for (int mask = 0; mask < 128; mask++) {
        if (__popcount(mask) != 5) continue;
        
        int five_cards[5];
        int idx = 0;
        for (int i = 0; i < 7; i++) {
            if (mask & (1 << i)) {
                five_cards[idx++] = all_cards[i];
            }
        }
        
        HandRank hand = evaluate_5_card_hand(five_cards);
        
        // Compare with best
        if (hand.category > best_hand.category) {
            best_hand = hand;
        } else if (hand.category == best_hand.category) {
            // Compare kickers
            for (int k = 0; k < 5; k++) {
                if (hand.kickers[k] > best_hand.kickers[k]) {
                    best_hand = hand;
                    break;
                } else if (hand.kickers[k] < best_hand.kickers[k]) {
                    break;
                }
            }
        }
    }
    
    results[hand_id] = best_hand;
}

// Evaluate PLO hand (4 hole + 5 board, must use exactly 2+3)
kernel void evaluate_plo_hands(
    device const int* hole_cards [[buffer(0)]],     // 4 per hand
    device const int* board_cards [[buffer(1)]],    // 5 cards
    device HandRank* results [[buffer(2)]],
    uint hand_id [[thread_position_in_grid]]
) {
    // Get this hand's hole cards
    int hole[4];
    for (int i = 0; i < 4; i++) {
        hole[i] = hole_cards[hand_id * 4 + i];
    }
    
    // Get board cards
    int board[5];
    for (int i = 0; i < 5; i++) {
        board[i] = board_cards[i];
    }
    
    HandRank best_hand;
    best_hand.category = -1;
    
    // C(4,2) * C(5,3) = 6 * 10 = 60 combinations
    for (int h_mask = 0; h_mask < 16; h_mask++) {
        if (__popcount(h_mask) != 2) continue;
        
        for (int b_mask = 0; b_mask < 32; b_mask++) {
            if (__popcount(b_mask) != 3) continue;
            
            // Build 5-card hand
            int five_cards[5];
            int idx = 0;
            
            // Add 2 from hole
            for (int i = 0; i < 4; i++) {
                if (h_mask & (1 << i)) {
                    five_cards[idx++] = hole[i];
                }
            }
            
            // Add 3 from board
            for (int i = 0; i < 5; i++) {
                if (b_mask & (1 << i)) {
                    five_cards[idx++] = board[i];
                }
            }
            
            HandRank hand = evaluate_5_card_hand(five_cards);
            
            // Compare with best
            if (hand.category > best_hand.category) {
                best_hand = hand;
            } else if (hand.category == best_hand.category) {
                for (int k = 0; k < 5; k++) {
                    if (hand.kickers[k] > best_hand.kickers[k]) {
                        best_hand = hand;
                        break;
                    } else if (hand.kickers[k] < best_hand.kickers[k]) {
                        break;
                    }
                }
            }
        }
    }
    
    results[hand_id] = best_hand;
}
```

---

## Metal GPU Implementation

### Integration with CFR Solver

```swift
class PokerCFRSolver {
    let device: MTLDevice
    let commandQueue: MTLCommandQueue
    let library: MTLLibrary
    
    // Hand evaluation pipelines
    var holdemEvalPipeline: MTLComputePipelineState?
    var ploEvalPipeline: MTLComputePipelineState?
    
    // Game state
    var gameState: any PokerGameState
    var infoSetMap: [AbstractedInfoSet: InfoSetData] = [:]
    
    init?(variant: PokerVariant, device: MTLDevice, commandQueue: MTLCommandQueue) {
        self.device = device
        self.commandQueue = commandQueue
        
        guard let library = device.makeDefaultLibrary() else {
            return nil
        }
        self.library = library
        
        // Initialize game state based on variant
        switch variant {
        case .nlh:
            self.gameState = TexasHoldemState(
                bettingStructure: .noLimit,
                players: [],
                pot: 0,
                sidePots: [],
                communityCards: [],
                street: nil,
                buttonIndex: 0,
                smallBlind: 1.0,
                bigBlind: 2.0,
                ante: 0.0,
                currentPlayerIndex: 0,
                currentBetToCall: 0,
                minRaiseAmount: 2.0,
                bettingRoundActions: [],
                allActions: [],
                deck: Deck(),
                isHandOver: false
            )
        default:
            fatalError("Variant not implemented yet")
        }
        
        // Compile evaluation kernels
        do {
            if let function = library.makeFunction(name: "evaluate_holdem_hands") {
                holdemEvalPipeline = try device.makeComputePipelineState(function: function)
            }
            if let function = library.makeFunction(name: "evaluate_plo_hands") {
                ploEvalPipeline = try device.makeComputePipelineState(function: function)
            }
        } catch {
            print("Failed to create pipelines: \(error)")
            return nil
        }
    }
    
    // Evaluate hands in parallel on GPU
    func evaluateHands(holeCards: [[Card]], board: [Card]) -> [HandRank] {
        // Convert to integer arrays
        let holeData = holeCards.flatMap { $0.map { $0.cardId } }
        let boardData = board.map { $0.cardId }
        
        // Create buffers
        guard let holeBuffer = device.makeBuffer(
            bytes: holeData,
            length: holeData.count * MemoryLayout<Int32>.stride,
            options: .storageModeShared
        ),
        let boardBuffer = device.makeBuffer(
            bytes: boardData,
            length: boardData.count * MemoryLayout<Int32>.stride,
            options: .storageModeShared
        ),
        let resultsBuffer = device.makeBuffer(
            length: holeCards.count * MemoryLayout<HandRank>.stride,
            options: .storageModeShared
        ) else {
            return []
        }
        
        // Dispatch kernel
        guard let pipeline = holdemEvalPipeline,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeComputeCommandEncoder() else {
            return []
        }
        
        encoder.setComputePipelineState(pipeline)
        encoder.setBuffer(holeBuffer, offset: 0, index: 0)
        encoder.setBuffer(boardBuffer, offset: 0, index: 1)
        encoder.setBuffer(resultsBuffer, offset: 0, index: 2)
        
        let threads = MTLSize(width: holeCards.count, height: 1, depth: 1)
        let threadgroup = MTLSize(width: min(256, holeCards.count), height: 1, depth: 1)
        encoder.dispatchThreads(threads, threadsPerThreadgroup: threadgroup)
        
        encoder.endEncoding()
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
        
        // Read results
        let resultsPointer = resultsBuffer.contents().bindMemory(
            to: HandRank.self,
            capacity: holeCards.count
        )
        return Array(UnsafeBufferPointer(start: resultsPointer, count: holeCards.count))
    }
}
```

---

## Integration Checklist

### For LLMs Implementing Poker Variants

- [ ] **Read poker_engine_llm_spec** for game rules
- [ ] **Read POKER_GAMES_REFERENCE.md** for implementation details
- [ ] **Read WASM_POSTFLOP_REFERENCE.md** for CFR algorithm
- [ ] Use provided data structures (Card, Player, Action, etc.)
- [ ] Implement game state transitions with `applyAction()`
- [ ] Implement information set construction with `InfoSet.from()`
- [ ] Implement hand evaluator as Metal kernel
- [ ] Test hand evaluation against known results
- [ ] Integrate with CFR solver
- [ ] Test on toy game first (Kuhn poker)
- [ ] Validate with Test Agent

### Variant-Specific Checks

**Texas Hold'em:**
- [ ] 2 hole cards per player
- [ ] 5 community cards (3+1+1)
- [ ] Can use 0, 1, or 2 hole cards
- [ ] 4 betting rounds

**PLO:**
- [ ] 4 hole cards per player
- [ ] MUST use exactly 2 from hole, 3 from board
- [ ] Pot-limit betting correctly implemented
- [ ] 60 combinations checked per hand

**2-7 Lowball:**
- [ ] Lower is better
- [ ] Aces count high only
- [ ] Straights and flushes count against
- [ ] Draw mechanism implemented
- [ ] Pre-draw and post-draw betting

**5-Card Draw:**
- [ ] 5 hole cards
- [ ] Standard high ranking
- [ ] Draw mechanism
- [ ] 2 betting rounds

---

## Quick Reference

| Concept | poker_engine_llm_spec | Our Implementation |
|---------|----------------------|-------------------|
| Card encoding | 0-51 integer | `Card.cardId` property |
| Game state | JSON schema | `PokerGameState` protocol |
| Info set | JSON schema | `InfoSet` struct |
| Hand eval | Described in text | Metal GPU kernels |
| Actions | String + amount | `Action` enum |
| Variants | String constants | `PokerVariant` enum |

---

**This document bridges the poker_engine_llm_spec with our Metal GPU solver architecture!**
