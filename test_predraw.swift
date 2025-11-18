import Foundation

// Test pre-draw classification
let testHands = [
    // PAT_VALUE examples
    ("7-5-4-3-2", ["7s", "5d", "4c", "3h", "2s"]),
    ("8-6-4-3-2", ["8c", "6s", "4d", "3s", "2h"]),
    
    // DRAW_1_TO_7 examples
    ("7-5-4-3-K", ["7c", "5d", "4h", "3s", "Kd"]),
    ("6-4-3-2-Q", ["6c", "4d", "3h", "2s", "Qc"]),
    
    // DRAW_1_TO_SMOOTH_8 examples
    ("8-5-4-3-K", ["8c", "5d", "4h", "3s", "Kd"]),
    ("8-6-4-3-Q", ["8c", "6d", "4h", "3s", "Qc"]),
    
    // PAT_SNOW examples (bad pats with blockers)
    ("Q-7-6-4-2", ["Qd", "7c", "6h", "4s", "2c"]),
    ("T-9-7-4-2", ["Ts", "9d", "7h", "4c", "2d"]),
    
    // DRAW_2_STRONG examples
    ("7-5-3-K-Q", ["7c", "5d", "3h", "Ks", "Qd"]),
    ("5-4-3-K-J", ["5c", "4d", "3h", "Ks", "Jc"]),
    
    // ONE_PAIR examples  
    ("7-7-5-3-2", ["7c", "7d", "5h", "3s", "2c"]),
    ("5-5-4-3-K", ["5c", "5d", "4h", "3s", "Kc"]),
]

print("Testing Pre-Draw Hand Classification\n")
print("="*60)

for (description, cards) in testHands {
    let cardObjs = cards.map { Card(notation: $0)! }
    let classId = Deuce7HandEvaluator.classifyPreDraw(cardObjs)
    let info = Deuce7PreDrawClass.get(classId)
    
    print("\nHand: \(description)")
    print("  Classification: \(classId.rawValue)")
    print("  Planned Draw: \(info.plannedDrawCount) cards")
    print("  Description: \(info.description)")
}

print("\n" + "="*60)
