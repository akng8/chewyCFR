# LLM Guide: Understanding and Modifying This Poker Solver

This document is specifically designed for Large Language Models (LLMs) like Claude, GPT-4, etc. to understand the codebase structure and make modifications effectively.

## 🎯 Quick Context for LLMs

**What this is:** A GPU-accelerated Counterfactual Regret Minimization (CFR) poker solver using Apple's Metal compute shaders.

**Architecture:** Swift host code coordinates Metal GPU kernels that run CFR iterations in parallel.

**Key insight:** Each "info set" (game state) is processed independently on the GPU, making this massively parallel.

---

## 📁 File Structure & Responsibilities

```
Sources/
├── main.swift          → Entry point, benchmarking, orchestration
├── CFRSolver.swift     → Swift class managing CFR algorithm & Metal
└── Shaders.metal       → GPU compute kernels (the parallel math)
```

### File Dependency Graph
```
main.swift
    ↓ creates
CFRSolver.swift
    ↓ uses
Shaders.metal (compiled into app)
```

---

## 🔧 Core Concepts for LLMs

### 1. Info Sets
- An "info set" represents a game state from one player's perspective
- We have `numInfoSets` of them (e.g., 1000)
- Each info set has `numActions` possible moves (typically 3: fold, call, raise)

### 2. CFR Data Structures (Structure of Arrays)
```
For 1000 info sets with 3 actions each:

regrets: [info0_act0, info0_act1, info0_act2, info1_act0, info1_act1, ...]
         |←   3 actions for info 0  →| |←  3 actions for info 1  →|

Total size: numInfoSets × numActions = 1000 × 3 = 3000 floats
```

### 3. GPU Parallelization
- Each GPU thread processes ONE info set
- 1000 info sets = 1000 parallel threads
- All info sets compute simultaneously

---

## 📝 Detailed File Breakdown

### main.swift - Entry Point

**Purpose:** Initialize Metal, run benchmarks, orchestrate everything

**Key Components:**

1. **MetalPokerSolver class** (lines 4-49)
   - Initializes Metal device and command queue
   - Loads shader library
   - Creates compute pipelines

2. **benchmark() function** (lines 51-64)
   - Times execution of code blocks
   - Prints performance metrics

3. **Main execution** (lines 66-116)
   - Creates solver
   - Runs multiple test configurations
   - Prints results

**How to modify:**

```swift
// To add a new test size:
let testConfigs = [
    // ... existing configs ...
    (name: "My Custom Size", infoSets: 5000, iterations: 500),
]

// To change number of actions:
CFRSolver(device: device, 
          commandQueue: queue,
          numInfoSets: 1000,
          numActions: 5)  // Change from 3 to 5
```

### CFRSolver.swift - Main Algorithm

**Purpose:** Implements CFR algorithm using Metal compute

**Class Structure:**

```swift
class CFRSolver {
    // Metal resources
    let device: MTLDevice
    let commandQueue: MTLCommandQueue
    
    // Compute pipelines (compiled shaders)
    var computeStrategyPipeline: MTLComputePipelineState?
    var updateRegretsPipeline: MTLComputePipelineState?
    // ... etc
    
    // Game parameters
    let numInfoSets: Int
    let numActions: Int
    
    // GPU buffers (allocated memory)
    var regretsBuffer: MTLBuffer?
    var strategiesBuffer: MTLBuffer?
    // ... etc
}
```

**Key Methods:**

1. **init()** (lines ~30-70)
   - Allocates GPU buffers
   - Creates compute pipelines
   - Initializes buffers to zero

2. **computeStrategies()** (lines ~72-100)
   - Calls `compute_strategy` shader
   - Converts regrets → current strategy via regret matching

3. **runIteration()** (lines ~102-115)
   - Main CFR iteration loop
   - Steps: compute strategy → get counterfactual values → update regrets → accumulate

4. **updateRegrets()** (lines ~130-155)
   - Calls `update_regrets` shader
   - Updates regret values based on counterfactual outcomes

5. **getAverageStrategy()** (lines ~180-210)
   - Computes final average strategy
   - Returns results as Swift array

**Buffer Access Pattern:**

```swift
// CPU → GPU: Write data
let pointer = buffer.contents().bindMemory(to: Float.self, capacity: count)
pointer[0] = 1.0

// GPU computes (happens in shader)

// GPU → CPU: Read results
let result = pointer[0]  // No copy needed (unified memory!)
```

**How to modify:**

```swift
// To add a new shader kernel:
if let function = library.makeFunction(name: "my_new_kernel") {
    myNewPipeline = try device.makeComputePipelineState(function: function)
}

// To dispatch a kernel:
encoder.setComputePipelineState(myPipeline)
encoder.setBuffer(myBuffer, offset: 0, index: 0)
encoder.dispatchThreads(
    MTLSize(width: numInfoSets, height: 1, depth: 1),
    threadsPerThreadgroup: MTLSize(width: 256, height: 1, depth: 1)
)
```

### Shaders.metal - GPU Kernels

**Purpose:** Parallel math operations running on GPU

**Key Kernels:**

1. **compute_strategy** (lines 27-57)
   ```metal
   // For EACH info set (in parallel):
   // 1. Sum positive regrets
   // 2. Normalize to probabilities (strategy)
   ```

2. **update_regrets** (lines 59-87)
   ```metal
   // For EACH info set (in parallel):
   // 1. Compute expected value of current strategy
   // 2. Update regrets: regret[a] += reach_prob × (value[a] - expected_value)
   ```

3. **accumulate_strategy** (lines 89-106)
   ```metal
   // For EACH info set (in parallel):
   // Add current strategy to cumulative sum (weighted by reach probability)
   ```

4. **compute_average_strategy** (lines 108-132)
   ```metal
   // For EACH info set (in parallel):
   // Normalize cumulative strategy to get time-averaged strategy
   ```

**Memory Layout (Critical for LLMs to understand):**

```metal
// Given: 3 info sets, 3 actions each

regrets buffer layout:
[i0_a0, i0_a1, i0_a2, i1_a0, i1_a1, i1_a2, i2_a0, i2_a1, i2_a2]
 ^                     ^                     ^
 Info set 0            Info set 1            Info set 2

// To access action 'a' of info set 'i':
uint base_idx = info_set_id * num_actions;
float value = regrets[base_idx + a];
```

**Thread Execution Model:**

```
GPU launches 1000 threads (one per info set):

Thread 0: Process info set 0
Thread 1: Process info set 1
Thread 2: Process info set 2
...
Thread 999: Process info set 999

All execute the SAME kernel code simultaneously!
```

**How to modify:**

```metal
// To add a new kernel:
kernel void my_new_kernel(
    device float* input [[buffer(0)]],
    device float* output [[buffer(1)]],
    constant uint& param [[buffer(2)]],
    uint thread_id [[thread_position_in_grid]]
) {
    // Your parallel computation here
    // Each thread processes one info set
    output[thread_id] = input[thread_id] * 2.0;
}
```

---

## 🔄 Complete Execution Flow

### From User's Perspective:
```
User runs: make run-release
    ↓
main.swift executes
    ↓
Creates MetalPokerSolver (initializes GPU)
    ↓
Creates CFRSolver (allocates buffers, compiles shaders)
    ↓
Runs iterations (calls runIteration() 1000 times)
    ↓
Each iteration:
    1. Compute strategies on GPU (compute_strategy kernel)
    2. Compute counterfactual values on CPU (placeholder)
    3. Update regrets on GPU (update_regrets kernel)
    4. Accumulate strategies on GPU (accumulate_strategy kernel)
    ↓
Get final average strategy
    ↓
Print results
```

### Under the Hood for One Iteration:
```
Swift: solver.runIteration()
    ↓
Swift: computeStrategies()
    ↓
Swift: Create command buffer & encoder
    ↓
Swift: Dispatch compute_strategy kernel
    ↓
GPU: 1000 threads execute compute_strategy in parallel
    ↓
GPU: Wait for completion
    ↓
Swift: computePlaceholderCounterfactualValues()
    ↓
Swift: updateRegrets()
    ↓
GPU: 1000 threads execute update_regrets in parallel
    ↓
Swift: accumulateStrategy()
    ↓
GPU: 1000 threads execute accumulate_strategy in parallel
    ↓
Done!
```

---

## 🎨 Common Modification Patterns for LLMs

### Pattern 1: Add a New GPU Kernel

**Swift side (CFRSolver.swift):**
```swift
// 1. Add pipeline state variable
var myNewPipeline: MTLComputePipelineState?

// 2. In init(), compile the kernel
if let function = library.makeFunction(name: "my_kernel") {
    myNewPipeline = try device.makeComputePipelineState(function: function)
}

// 3. Create method to dispatch it
func runMyKernel() {
    guard let pipeline = myNewPipeline,
          let commandBuffer = commandQueue.makeCommandBuffer(),
          let encoder = commandBuffer.makeComputeCommandEncoder(),
          let buffer = myBuffer else {
        return
    }
    
    encoder.setComputePipelineState(pipeline)
    encoder.setBuffer(buffer, offset: 0, index: 0)
    
    let threads = MTLSize(width: numInfoSets, height: 1, depth: 1)
    let threadgroup = MTLSize(width: 256, height: 1, depth: 1)
    encoder.dispatchThreads(threads, threadsPerThreadgroup: threadgroup)
    
    encoder.endEncoding()
    commandBuffer.commit()
    commandBuffer.waitUntilCompleted()
}
```

**Metal side (Shaders.metal):**
```metal
kernel void my_kernel(
    device const float* input [[buffer(0)]],
    device float* output [[buffer(1)]],
    uint info_set_id [[thread_position_in_grid]]
) {
    // Process one info set per thread
    output[info_set_id] = input[info_set_id] * 2.0;
}
```

### Pattern 2: Add a New Buffer

```swift
// 1. In CFRSolver, add buffer variable
var myNewBuffer: MTLBuffer?

// 2. In init(), allocate it
let bufferSize = numInfoSets * numActions * MemoryLayout<Float>.stride
myNewBuffer = device.makeBuffer(length: bufferSize, options: .storageModeShared)

// 3. Initialize if needed
if let buffer = myNewBuffer?.contents().bindMemory(to: Float.self, 
                                                    capacity: numInfoSets * numActions) {
    for i in 0..<(numInfoSets * numActions) {
        buffer[i] = 0.0
    }
}

// 4. Use in kernels
encoder.setBuffer(myNewBuffer, offset: 0, index: 3) // index 3 for [[buffer(3)]]
```

### Pattern 3: Change Array Layout

**Current (Structure of Arrays):**
```
regrets: [i0_a0, i0_a1, i0_a2, i1_a0, i1_a1, i1_a2, ...]
```

**Alternative (Array of Structures) - NOT RECOMMENDED:**
```
struct InfoSetData {
    float regrets[3];
    float strategies[3];
};
// Less efficient for GPU!
```

**Why SoA is better:** All threads access consecutive memory locations → better cache/coalescing.

### Pattern 4: Add More Actions

```swift
// In main.swift, change initialization:
CFRSolver(device: device,
          commandQueue: queue,
          numInfoSets: 1000,
          numActions: 5)  // Was 3, now 5

// Shaders automatically adapt! They use num_actions parameter.
// No shader code changes needed.
```

---

## 🐛 Common Issues for LLMs to Watch For

### Issue 1: Buffer Index Calculation
```metal
// ❌ WRONG: Accessing wrong memory
float value = regrets[info_set_id + action_id];

// ✅ CORRECT: Use base_idx
uint base_idx = info_set_id * num_actions;
float value = regrets[base_idx + action_id];
```

### Issue 2: Forgetting to Wait
```swift
// ❌ WRONG: Reading buffer before GPU finishes
commandBuffer.commit()
let result = buffer.contents()  // RACE CONDITION!

// ✅ CORRECT: Wait for completion
commandBuffer.commit()
commandBuffer.waitUntilCompleted()
let result = buffer.contents()  // Safe now
```

### Issue 3: Buffer Size Mismatch
```swift
// ❌ WRONG: Size doesn't match data
let size = numInfoSets * MemoryLayout<Float>.stride

// ✅ CORRECT: Include all actions
let size = numInfoSets * numActions * MemoryLayout<Float>.stride
```

### Issue 4: Thread Count vs Data Size
```swift
// ❌ WRONG: Not enough threads
let threads = MTLSize(width: 100, height: 1, depth: 1)  // Only 100 threads
// But we have 1000 info sets!

// ✅ CORRECT: One thread per info set
let threads = MTLSize(width: numInfoSets, height: 1, depth: 1)
```

---

## 📚 Reference: Metal API Quick Guide

### Device & Queue
```swift
let device = MTLCreateSystemDefaultDevice()!
let queue = device.makeCommandQueue()!
```

### Buffers
```swift
// Allocate
let buffer = device.makeBuffer(length: sizeInBytes, options: .storageModeShared)

// Write (CPU → GPU)
let ptr = buffer.contents().bindMemory(to: Float.self, capacity: count)
ptr[index] = value

// Read (GPU → CPU) - same pointer!
let result = ptr[index]
```

### Compute Pipeline
```swift
// Compile shader
let library = device.makeDefaultLibrary()!
let function = library.makeFunction(name: "kernel_name")!
let pipeline = try! device.makeComputePipelineState(function: function)
```

### Dispatch
```swift
let commandBuffer = queue.makeCommandBuffer()!
let encoder = commandBuffer.makeComputeCommandEncoder()!

encoder.setComputePipelineState(pipeline)
encoder.setBuffer(buffer, offset: 0, index: 0)
encoder.dispatchThreads(
    MTLSize(width: workCount, height: 1, depth: 1),
    threadsPerThreadgroup: MTLSize(width: 256, height: 1, depth: 1)
)

encoder.endEncoding()
commandBuffer.commit()
commandBuffer.waitUntilCompleted()
```

---

## 🧠 Mental Model for LLMs

Think of this codebase as:

1. **Swift = Conductor** - Orchestrates everything, moves data around
2. **Metal Shaders = Orchestra** - 1000 musicians playing simultaneously
3. **Buffers = Sheet Music** - Data that everyone reads/writes
4. **Command Buffer = Musical Score** - Sequence of instructions

Each CFR iteration is like:
- **Measure 1:** All musicians compute their strategy (compute_strategy)
- **Measure 2:** All musicians update their regrets (update_regrets)
- **Measure 3:** All musicians accumulate their strategies (accumulate_strategy)

All happening in parallel, synchronized by the GPU hardware.

---

## ✅ Verification Checklist for LLM Modifications

Before claiming a modification is complete, verify:

- [ ] Buffer sizes are correct (numInfoSets × numActions × sizeof(Float))
- [ ] Kernel dispatch uses correct thread count
- [ ] Buffer indices use `base_idx = info_set_id * num_actions`
- [ ] Command buffer waits before CPU reads results
- [ ] Pipeline state is created in init()
- [ ] Error handling is present (guard let)
- [ ] Comments explain the "why" not just the "what"

---

## 📖 Example: Adding Hand Evaluation Kernel

**Task:** Add a kernel to evaluate poker hand strength

**Swift code (add to CFRSolver.swift):**

```swift
// 1. Add pipeline and buffer
var handEvalPipeline: MTLComputePipelineState?
var handStrengthsBuffer: MTLBuffer?

// 2. In init(), add compilation
if let function = library.makeFunction(name: "evaluate_hand_strength") {
    handEvalPipeline = try device.makeComputePipelineState(function: function)
}

// 3. Allocate buffer
handStrengthsBuffer = device.makeBuffer(
    length: numInfoSets * MemoryLayout<Float>.stride,
    options: .storageModeShared
)

// 4. Add method to call it
func evaluateHandStrengths(hands: [UInt32]) {
    guard let pipeline = handEvalPipeline,
          let cmdBuffer = commandQueue.makeCommandBuffer(),
          let encoder = cmdBuffer.makeComputeCommandEncoder(),
          let strengthBuffer = handStrengthsBuffer else {
        return
    }
    
    // Create input buffer with hand data
    let handsBuffer = device.makeBuffer(
        bytes: hands,
        length: hands.count * MemoryLayout<UInt32>.stride,
        options: .storageModeShared
    )!
    
    encoder.setComputePipelineState(pipeline)
    encoder.setBuffer(handsBuffer, offset: 0, index: 0)
    encoder.setBuffer(strengthBuffer, offset: 0, index: 1)
    
    let threads = MTLSize(width: hands.count, height: 1, depth: 1)
    let threadgroup = MTLSize(width: 256, height: 1, depth: 1)
    encoder.dispatchThreads(threads, threadsPerThreadgroup: threadgroup)
    
    encoder.endEncoding()
    cmdBuffer.commit()
    cmdBuffer.waitUntilCompleted()
}
```

**Metal code (add to Shaders.metal):**

```metal
// Hand evaluation kernel
kernel void evaluate_hand_strength(
    device const uint* hand_cards [[buffer(0)]],
    device float* hand_strengths [[buffer(1)]],
    uint hand_id [[thread_position_in_grid]]
) {
    // Get the two hole cards for this hand
    uint card1 = hand_cards[hand_id * 2];
    uint card2 = hand_cards[hand_id * 2 + 1];
    
    // Simplified evaluation (replace with real poker logic)
    // For now, just use card ranks as proxy for strength
    uint rank1 = card1 % 13;  // 0-12 (deuce through ace)
    uint rank2 = card2 % 13;
    
    // Normalize to 0.0-1.0
    float strength = float(rank1 + rank2) / 26.0;
    hand_strengths[hand_id] = strength;
}
```

Done! Now you can call `solver.evaluateHandStrengths(hands: [0, 1, 2, 3, ...])` and it will compute in parallel on the GPU.

---

## 🎯 Summary for LLMs

**This codebase is structured for GPU parallelism:**
- Each info set is independent → perfect for parallel processing
- Swift manages Metal resources and orchestrates execution
- Metal shaders do the heavy math in parallel
- Unified memory eliminates copying overhead

**To modify effectively:**
1. Understand the data layout (Structure of Arrays)
2. Remember each thread processes ONE info set
3. Use base_idx = info_set_id × num_actions for indexing
4. Always wait for GPU completion before reading results
5. Follow the patterns shown above

**The code is already reasonably LLM-friendly because:**
- Clear separation of concerns (3 files)
- Consistent naming conventions
- Buffer management is explicit
- Each method has a single responsibility
- Comments explain the "why"

Now you can confidently modify, extend, or debug this poker solver!
