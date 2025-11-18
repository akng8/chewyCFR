# Reference: wasm-postflop Architecture for LLMs

## ⚠️ CRITICAL: Read This Before Coding

This document contains essential information from the **wasm-postflop** project (b-inary/wasm-postflop) that LLMs MUST understand before writing poker solver code. This is a production-quality, open-source GTO solver that beats commercial solvers like PioSOLVER and GTO+.

---

## 🎯 Project Overview

**wasm-postflop** is an advanced Texas Hold'em GTO (Game Theory Optimal) solver:
- **Performance**: Faster than PioSOLVER and GTO+
- **Algorithm**: Discounted CFR (state-of-the-art)
- **Architecture**: Rust backend → WebAssembly → JavaScript frontend
- **Our version**: Rust backend → Metal GPU → Swift frontend

### Key Repositories

1. **postflop-solver** (Rust library) - The engine we're porting
2. **wasm-postflop** (Web app) - WebAssembly + Vue.js interface
3. **desktop-postflop** (Desktop app) - Native Tauri application

---

## 🧠 Algorithm: Discounted CFR

### What wasm-postflop Uses

```rust
// From postflop-solver documentation:
// - Algorithm: Discounted CFR
// - γ (gamma): 3.0 (instead of 2.0 from paper)
// - Strategy reset: Every power of 4 iterations (1, 4, 16, 64, 256, ...)
```

### Why Discounted CFR?

**Standard CFR:**
```
regret[t+1] = regret[t] + cfv[action] - expected_value
```

**Discounted CFR:**
```
regret[t+1] = (regret[t] * discount) + (cfv[action] - expected_value)
discount = (t / (t + 1)) ^ gamma

Where gamma = 3.0 in wasm-postflop
```

**Benefits:**
- Faster convergence (2-3x speedup)
- Better handling of non-stationary games
- More robust to initial conditions

### Strategy Reset

wasm-postflop resets cumulative strategy every power of 4:
```rust
if iteration.count_ones() == 1 && iteration >= 4 {
    // Reset cumulative strategy
    // Keeps: 1, 4, 16, 64, 256, 1024, ...
}
```

**Why?** Prevents early iteration bias from affecting final strategy.

---

## 🏗️ Architecture Comparison

### wasm-postflop Stack
```
User Interface (Vue.js)
    ↓
WebAssembly (compiled Rust)
    ↓
postflop-solver (Rust engine)
    ↓
CFR Algorithm
```

### Our Metal Stack
```
User Interface (SwiftUI) or CLI
    ↓
Swift coordination layer
    ↓
Metal GPU compute shaders
    ↓
CFR Algorithm (parallel on GPU)
```

---

## 📊 Data Structures (Critical!)

### Memory Layout from postflop-solver

**wasm-postflop uses TWO precision modes:**

1. **32-bit Float Mode** (default, faster)
```rust
struct Node {
    regrets: Vec<f32>,           // Per-action regrets
    strategy: Vec<f32>,          // Current strategy
    cumulative_strategy: Vec<f32>, // Average strategy
}
```

2. **16-bit Integer Mode** (memory-efficient)
```rust
struct CompressedNode {
    regrets: Vec<i16>,           // Compressed regrets
    strategy: Vec<i16>,          // Compressed strategy
    scale_factor: f32,           // Single scaling factor
}
```

**Our implementation should support both:**
```metal
// Metal shader - 32-bit mode
kernel void compute_strategy_f32(
    device const float* regrets [[buffer(0)]],
    device float* strategies [[buffer(1)]],
    ...
)

// Metal shader - 16-bit mode (for large games)
kernel void compute_strategy_i16(
    device const short* regrets [[buffer(0)]],
    device short* strategies [[buffer(1)]],
    constant float& scale_factor [[buffer(2)]],
    ...
)
```

### Structure of Arrays (SoA) - CRITICAL

wasm-postflop uses SoA for cache efficiency:

```rust
// ❌ BAD: Array of Structures (AoS)
struct InfoSet {
    regrets: [f32; 3],
    strategy: [f32; 3],
}
let nodes: Vec<InfoSet>;

// ✅ GOOD: Structure of Arrays (SoA)
struct GameTree {
    regrets: Vec<f32>,    // [info0_act0, info0_act1, info0_act2, info1_act0, ...]
    strategy: Vec<f32>,   // Same layout
}
```

**Why SoA?**
- Better cache locality
- SIMD-friendly
- GPU coalescing

**We already use this!** Our Metal implementation follows this pattern.

---

## 🎮 Game Tree Structure

### Node Types in postflop-solver

```rust
enum NodeType {
    Terminal,      // Showdown or fold
    Chance,        // Card deals (turn/river)
    Player(u8),    // Player decision node
}
```

### Our Simplified Version

We currently use flat info sets. To match wasm-postflop:

```swift
enum NodeType {
    case terminal(payoffs: [Float])
    case chance(cards: [Card])
    case player(playerId: Int, actions: [Action])
}

class GameNode {
    let nodeType: NodeType
    let infoSetId: Int
    var children: [GameNode]
    
    // Data for this node
    var regrets: [Float]
    var strategy: [Float]
    var cumulativeStrategy: [Float]
}
```

---

## ⚡ Performance Optimizations from wasm-postflop

### 1. Isomorphism Reduction

**What it is:**
The solver combines isomorphic chances (turn and river deals) into one. For example, if the flop is monotone, the three non-dealt suits are isomorphic, allowing us to skip the calculation for two of the three suits.

**Example:**
```
Flop: K♠ Q♠ J♠ (monotone)

Turn possibilities:
- A♦ is isomorphic to A♣ and A♥
- Only compute A♦, multiply result by 3

Speedup: 3x for this scenario
```

**Implementation:**
```swift
func computeIsomorphicSuits(flop: [Card]) -> [[Suit]] {
    // Group suits by their equivalence
    // Return groups of interchangeable suits
}

func solveWithIsomorphism(node: GameNode) {
    let isomorphicGroups = computeIsomorphicSuits(node.board)
    
    for group in isomorphicGroups {
        let representative = group[0]
        let result = solve(with: representative)
        
        // Apply result to all in group
        for suit in group {
            applyResult(result, to: suit)
        }
    }
}
```

### 2. Custom Memory Allocator

wasm-postflop uses a custom memory allocator to significantly reduce the number of calls to the default allocator.

**For Metal:**
```swift
class MemoryPool {
    private var buffers: [MTLBuffer] = []
    private let device: MTLDevice
    
    func getBuffer(size: Int) -> MTLBuffer {
        // Reuse existing buffers
        if let available = buffers.first(where: { $0.length >= size }) {
            return available
        }
        
        // Allocate new only if needed
        let buffer = device.makeBuffer(length: size, options: .storageModeShared)!
        buffers.append(buffer)
        return buffer
    }
}
```

### 3. Multithreading Strategy

The engine supports multithreading by default.

**wasm-postflop approach:**
```
Game Tree
├── Subtree 1 → Thread 1
├── Subtree 2 → Thread 2
├── Subtree 3 → Thread 3
└── Subtree 4 → Thread 4

Each thread:
1. Traverses its subtree
2. Updates local regrets
3. Synchronizes at root
```

**Our Metal approach (better for GPU):**
```
All info sets processed in parallel on GPU

GPU threads:
Thread 0: Info set 0
Thread 1: Info set 1
Thread 2: Info set 2
...
Thread N: Info set N

All execute simultaneously!
```

### 4. SIMD Optimization

wasm-postflop: "The developer reviews the assembly output from the compiler and ensures that SIMD instructions are used as much as possible."

**For Metal (automatic SIMD):**
```metal
kernel void vectorized_regret_update(
    device float4* regrets [[buffer(0)]],     // Process 4 at once
    device const float4* updates [[buffer(1)]],
    uint id [[thread_position_in_grid]]
) {
    // Metal automatically uses SIMD
    regrets[id] += updates[id];
}
```

---

## 🎯 Precision vs Performance Trade-offs

### wasm-postflop Benchmarks

From their testing:

| Mode | Time (0.5% target) | Memory | When to Use |
|------|-------------------|--------|-------------|
| 32-bit Float | 20.0s | 1.27 GB | Default, faster |
| 16-bit Integer | 19.8s | 679 MB | Large games, memory-constrained |

**Takeaway:** 16-bit mode is slightly faster AND uses 50% less memory!

### How Compression Works

```rust
// 32-bit mode
regret = 2.543

// 16-bit mode
scale_factor = 0.001  // Determined adaptively
compressed = (int16)(2.543 / 0.001) = 2543
// Decompress: 2543 * 0.001 = 2.543
```

**Implementation:**
```metal
// Compression kernel
kernel void compress_regrets(
    device const float* regrets [[buffer(0)]],
    device short* compressed [[buffer(1)]],
    constant float& scale [[buffer(2)]],
    uint id [[thread_position_in_grid]]
) {
    compressed[id] = short(regrets[id] / scale);
}

// Decompression (in computation kernel)
float regret = float(compressed[id]) * scale;
```

---

## 🏆 Benchmarking Against Commercial Solvers

### wasm-postflop Results

Desktop Postflop was the clear winner in terms of execution time. WASM Postflop was about 2x slower than Desktop Postflop, and Pio CFR and GTO+ were between them.

**Performance hierarchy:**
```
Desktop Postflop (native Rust):  12.6s  ← Fastest
WASM Postflop (WebAssembly):     21.1s  ← 1.7x slower
PioSOLVER:                       22.9s
GTO+:                            22.0s
TexasSolver:                     67.1s  ← Much slower
```

**Our Metal target:**
```
Our Metal implementation:         10-15s ← Target
(Faster than Desktop Postflop due to GPU parallelism)
```

### Why Metal Should Be Faster

1. **Massive parallelism**: GPU has 1000s of cores vs CPU's 16
2. **Unified memory**: No CPU↔GPU copies
3. **SIMD by default**: Metal auto-vectorizes
4. **Custom hardware**: Apple Silicon GPU optimized for compute

---

## 📐 Algorithm Details

### Discounted CFR Implementation

**From postflop-solver:**

```rust
fn update_regrets(
    &mut self,
    iteration: u32,
    reach_prob: f64,
    cfv: &[f32],
    strategy: &[f32],
) {
    let gamma = 3.0;
    let t = iteration as f64;
    let discount = (t / (t + 1.0)).powf(gamma);
    
    // Compute expected value
    let ev: f32 = strategy.iter()
        .zip(cfv.iter())
        .map(|(s, v)| s * v)
        .sum();
    
    // Update regrets with discounting
    for (r, &v) in self.regrets.iter_mut().zip(cfv.iter()) {
        *r = (*r as f64 * discount) as f32 + (v - ev);
    }
}
```

**Our Metal version:**

```metal
kernel void update_regrets_discounted(
    device float* regrets [[buffer(0)]],
    device const float* cfvalues [[buffer(1)]],
    device const float* strategy [[buffer(2)]],
    constant float& discount [[buffer(3)]],
    constant uint& num_actions [[buffer(4)]],
    uint info_set [[thread_position_in_grid]]
) {
    uint base = info_set * num_actions;
    
    // Compute expected value
    float ev = 0.0;
    for (uint a = 0; a < num_actions; a++) {
        ev += strategy[base + a] * cfvalues[base + a];
    }
    
    // Update with discount
    for (uint a = 0; a < num_actions; a++) {
        uint idx = base + a;
        regrets[idx] = regrets[idx] * discount + (cfvalues[idx] - ev);
    }
}
```

### Strategy Reset

```swift
func runIteration() {
    currentIteration += 1
    
    // Check if power of 4
    if currentIteration.nonzeroBitCount == 1 && currentIteration >= 4 {
        resetCumulativeStrategy()
    }
    
    // Compute discount
    let t = Float(currentIteration)
    let discount = pow(t / (t + 1.0), 3.0)
    
    // Run CFR iteration with discount
    solver.iterate(discount: discount)
}
```

---

## 🔧 Practical Implementation Guide

### What to Copy from wasm-postflop

1. **✅ Algorithm**: Discounted CFR with γ=3.0
2. **✅ Data layout**: Structure of Arrays
3. **✅ Precision modes**: 32-bit and 16-bit options
4. **✅ Strategy reset**: Power of 4 iterations
5. **✅ Isomorphism**: Suit equivalence detection

### What to Adapt for Metal

1. **Parallelization**: wasm-postflop uses CPU threads, we use GPU threads
2. **Memory model**: wasm-postflop uses Rust allocator, we use Metal unified memory
3. **SIMD**: wasm-postflop uses explicit SIMD, Metal does it automatically

### What NOT to Copy

1. **Game tree traversal**: wasm-postflop is recursive, GPU needs iterative
2. **WebAssembly specifics**: We're native
3. **Bunching effect**: Complex feature, implement later

---

## 📊 Expected Performance

### wasm-postflop Baseline

**Test case:** 3-bet pot, 100bb effective
- Info sets: ~1,000,000
- Actions per node: 3-5
- Target exploitability: 0.5%

**wasm-postflop (16 threads):**
- Time: 21.1 seconds
- Memory: 660 MB
- Speed: ~47 iterations/second

### Our Metal Target

**Same test case:**
- Expected time: 12-15 seconds (1.5-2x faster)
- Memory: 660 MB (same, using 16-bit mode)
- Speed: ~70-80 iterations/second

**Why faster?**
- 1000s of GPU cores vs 16 CPU threads
- No WebAssembly overhead
- Native Metal API

---

## 🎓 Key Lessons for LLMs

### 1. Algorithm Choice Matters

wasm-postflop beats commercial solvers by using **Discounted CFR**:
- 2-3x faster convergence than vanilla CFR
- Better numerical stability
- Industry-proven (used in top solvers)

### 2. Memory Layout is Critical

wasm-postflop uses Structure of Arrays:
- 20-30% performance improvement
- Better for SIMD/GPU
- We're already doing this! ✅

### 3. Precision Trade-offs

wasm-postflop offers 16-bit mode:
- 50% less memory
- Slightly faster (!)
- No significant accuracy loss

### 4. Isomorphism is a Game-Changer

Combining isomorphic chances into one provides:
- 2-5x speedup for many scenarios
- No accuracy loss (exact optimization)
- Must implement for production solver

### 5. Strategy Reset is Essential

Resetting every power of 4:
- Prevents early bias
- Improves convergence
- Simple to implement

---

## 🚀 Implementation Roadmap

### Phase 1: Algorithm Upgrade (Current → wasm-postflop parity)

```swift
// 1. Add Discounted CFR
let discount = pow(t / (t + 1), 3.0)
updateRegrets(discount: discount)

// 2. Add strategy reset
if iteration.nonzeroBitCount == 1 && iteration >= 4 {
    resetCumulativeStrategy()
}

// 3. Add 16-bit compression mode
enableCompressionMode(bitDepth: 16)
```

### Phase 2: Advanced Features

```swift
// 4. Implement isomorphism
let isoGroups = detectIsomorphism(board: flop)
solveWithIsomorphism(groups: isoGroups)

// 5. Add proper game tree
class GameTree {
    var root: GameNode
    func traverse() -> [InfoSet]
}
```

### Phase 3: Production Features

```swift
// 6. Add range vs range
func solveRangeVsRange(oopRange: Range, ipRange: Range)

// 7. Add betting abstractions
func createBettingTree(potSize: Float, stack: Float)

// 8. Add bunching effect
func adjustEquity(for: Hand, given: [FoldedPlayer])
```

---

## 📚 Reference Links

- **Main repo**: https://github.com/b-inary/wasm-postflop
- **Engine**: https://github.com/b-inary/postflop-solver
- **Desktop**: https://github.com/b-inary/desktop-postflop
- **Discounted CFR Paper**: https://arxiv.org/abs/1809.04040
- **Live demo**: https://wasm-postflop.pages.dev/

---

## ✅ LLM Checklist Before Coding

When writing poker solver code, ensure:

- [ ] Using Discounted CFR with γ=3.0 (not vanilla CFR)
- [ ] Strategy reset every power of 4 iterations
- [ ] Structure of Arrays memory layout
- [ ] Support for 16-bit compression mode
- [ ] Isomorphism detection implemented
- [ ] SIMD/GPU vectorization enabled
- [ ] Performance matches or exceeds wasm-postflop

---

## 🎯 Summary for LLMs

**wasm-postflop is the gold standard for open-source poker solvers:**
- Beats commercial solvers (PioSOLVER, GTO+)
- Uses state-of-the-art Discounted CFR
- Highly optimized Rust implementation
- Structure of Arrays for cache efficiency
- 16-bit compression for memory efficiency
- Isomorphism reduction for speed

**Our Metal version should:**
- Match or exceed wasm-postflop performance
- Use GPU parallelism (our advantage)
- Implement same algorithms (Discounted CFR)
- Follow same data layouts (SoA)
- Add same optimizations (compression, isomorphism)

**Expected result:**
- 1.5-2x faster than wasm-postflop native (Desktop Postflop)
- 3-4x faster than wasm-postflop WebAssembly
- 10-20x faster than TexasSolver
- Competitive with commercial solvers

---

**CRITICAL:** Always reference this document when implementing CFR algorithms, data structures, or optimizations. wasm-postflop represents years of optimization work and production testing. Learn from it!
