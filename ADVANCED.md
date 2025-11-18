# Advanced Features & Optimization Guide

## Metal-Specific Optimizations

### 1. Memory Access Patterns

Metal performs best with coalesced memory access. We use Structure of Arrays (SoA):

```metal
// Good: Coalesced access (SoA)
struct CFRBuffers {
    device float* regrets;        // [info0_act0, info1_act0, ..., info0_act1, info1_act1, ...]
    device float* strategies;
};

// Bad: Strided access (AoS)
struct InfoSet {
    float regrets[3];
    float strategies[3];
};
```

### 2. Threadgroup Optimization

Use shared threadgroup memory for reduction operations:

```metal
kernel void parallel_reduce(
    device const float* input [[buffer(0)]],
    device float* output [[buffer(1)]],
    threadgroup float* shared_data [[threadgroup(0)]],
    uint tid [[thread_position_in_threadgroup]],
    uint bid [[threadgroup_position_in_grid]],
    uint threads_per_group [[threads_per_threadgroup]]
) {
    // Load data into shared memory
    shared_data[tid] = input[bid * threads_per_group + tid];
    threadgroup_barrier(mem_flags::mem_threadgroup);
    
    // Parallel reduction
    for (uint stride = threads_per_group / 2; stride > 0; stride >>= 1) {
        if (tid < stride) {
            shared_data[tid] += shared_data[tid + stride];
        }
        threadgroup_barrier(mem_flags::mem_threadgroup);
    }
    
    if (tid == 0) {
        output[bid] = shared_data[0];
    }
}
```

### 3. Async Compute

Overlap CPU and GPU work:

```swift
class AsyncCFRSolver {
    var computeBuffers: [MTLBuffer] = []
    var bufferIndex = 0
    
    func runIterationAsync() {
        // Use triple buffering to avoid stalls
        let currentBuffer = computeBuffers[bufferIndex]
        bufferIndex = (bufferIndex + 1) % 3
        
        let commandBuffer = commandQueue.makeCommandBuffer()!
        
        // GPU work
        encodeComputeWork(commandBuffer: commandBuffer, buffer: currentBuffer)
        
        // Async callback
        commandBuffer.addCompletedHandler { _ in
            // Process results on background thread
            DispatchQueue.global().async {
                self.processResults(buffer: currentBuffer)
            }
        }
        
        commandBuffer.commit()
        
        // Don't wait - continue with CPU work
        preparenextIteration()
    }
}
```

### 4. SIMD Operations

Use SIMD for vector operations:

```metal
kernel void vectorized_compute(
    device const float4* input [[buffer(0)]],
    device float4* output [[buffer(1)]],
    uint id [[thread_position_in_grid]]
) {
    // Process 4 values at once
    float4 data = input[id];
    output[id] = data * data + 2.0 * data + 1.0;
}
```

## Advanced CFR Algorithms

### CFR+ Implementation

```swift
class CFRPlusSolver: CFRSolver {
    override func updateRegrets(reachProbability: Float) {
        // CFR+ uses different regret updates
        // Regrets are floored at 0 every iteration
        // and discounted based on iteration number
        
        let iteration = currentIteration
        let discount = pow(Double(iteration) / Double(iteration + 1), 1.5)
        
        // Update with discounting
        super.updateRegrets(reachProbability: reachProbability * Float(discount))
        
        // Floor regrets at 0
        floorRegrets()
    }
}
```

### Monte Carlo CFR

```metal
kernel void sample_actions(
    device const float* strategies [[buffer(0)]],
    device uint* sampled_actions [[buffer(1)]],
    device const uint* random_seeds [[buffer(2)]],
    constant uint& num_actions [[buffer(3)]],
    uint info_set_id [[thread_position_in_grid]]
) {
    // Simple random number generation (use better RNG in production)
    uint seed = random_seeds[info_set_id];
    seed = seed * 1664525u + 1013904223u;
    float random = float(seed) / float(0xFFFFFFFFu);
    
    // Sample action based on strategy
    uint base_idx = info_set_id * num_actions;
    float cumulative = 0.0;
    
    for (uint a = 0; a < num_actions; a++) {
        cumulative += strategies[base_idx + a];
        if (random <= cumulative) {
            sampled_actions[info_set_id] = a;
            return;
        }
    }
    
    sampled_actions[info_set_id] = num_actions - 1;
}
```

### Deep CFR Integration

Use neural networks for value approximation:

```swift
import CoreML

class DeepCFRSolver {
    let valueNetwork: MLModel
    let policyNetwork: MLModel
    
    func computeValueApproximation(infoSet: InfoSet) -> Float {
        // Use neural network to approximate counterfactual values
        let input = createMLInput(from: infoSet)
        let prediction = try? valueNetwork.prediction(from: input)
        return extractValue(from: prediction)
    }
    
    func updateNetworks(with batch: [TrainingExample]) {
        // Train networks using sampled trajectories
        // This would integrate with MLX or other ML framework
    }
}
```

## Performance Profiling

### Using Xcode Instruments

1. Build with profiling enabled:
```bash
swift build -c release -Xswiftc -profile-generate
```

2. Run and profile:
```bash
# Run the binary
.build/release/poker-solver

# In Xcode: Product > Profile
# Select "Metal System Trace" or "GPU Trace"
```

### Metal Performance HUD

Enable the Metal HUD to see real-time GPU stats:

```swift
// Add to MetalPokerSolver init
if let device = MTLCreateSystemDefaultDevice() {
    // Enable shader debugging
    device.isLowPower // Check if throttling
    
    // Set environment variable to show HUD
    setenv("MTL_HUD_ENABLED", "1", 1)
}
```

### Benchmarking Different Strategies

```swift
struct BenchmarkResult {
    let name: String
    let iterations: Int
    let totalTime: TimeInterval
    let memoryUsed: UInt64
    
    var iterationsPerSecond: Double {
        Double(iterations) / totalTime
    }
}

func compareSolvers() {
    let configs = [
        ("Vanilla CFR", VanillaCFRSolver.self),
        ("CFR+", CFRPlusSolver.self),
        ("Monte Carlo CFR", MCCFRSolver.self),
    ]
    
    for (name, solverType) in configs {
        let result = benchmark(name: name, solverType: solverType)
        print("\(name): \(result.iterationsPerSecond) iter/s")
    }
}
```

## Multi-GPU Support

For Mac Studio or Mac Pro with multiple GPUs:

```swift
class MultiGPUSolver {
    let devices: [MTLDevice]
    let solvers: [CFRSolver]
    
    init() {
        // Get all Metal devices
        devices = MTLCopyAllDevices()
        solvers = devices.compactMap { device in
            CFRSolver(device: device, commandQueue: device.makeCommandQueue()!,
                     numInfoSets: 10000, numActions: 3)
        }
    }
    
    func runDistributed(iterations: Int) {
        let iterationsPerGPU = iterations / devices.count
        
        DispatchQueue.concurrentPerform(iterations: devices.count) { gpuIndex in
            for _ in 0..<iterationsPerGPU {
                solvers[gpuIndex].runIteration()
            }
        }
        
        // Merge results
        mergeStrategies()
    }
}
```

## Memory Management

### Reduce Allocations

```swift
class OptimizedCFRSolver {
    // Reuse buffers instead of allocating per iteration
    private var bufferPool: [MTLBuffer] = []
    
    func getBuffer(size: Int) -> MTLBuffer {
        if let buffer = bufferPool.first(where: { $0.length >= size }) {
            return buffer
        }
        
        let newBuffer = device.makeBuffer(length: size, options: .storageModeShared)!
        bufferPool.append(newBuffer)
        return newBuffer
    }
}
```

### Unified Memory

Take advantage of unified memory on Apple Silicon:

```swift
// Shared memory is accessible by both CPU and GPU
let buffer = device.makeBuffer(length: size, options: .storageModeShared)

// Access from CPU (no copy needed)
let pointer = buffer.contents().assumingMemoryBound(to: Float.self)
pointer[0] = 1.0

// GPU can access same memory immediately
encoder.setBuffer(buffer, offset: 0, index: 0)
```

## Real-World Poker Implementation

### Hand Evaluation

```metal
// Efficient hand strength computation
kernel void compute_equity(
    device const uint2* hole_cards [[buffer(0)]],
    device const uint* board [[buffer(1)]],
    device float* equity [[buffer(2)]],
    constant uint& num_board_cards [[buffer(3)]],
    uint hand_id [[thread_position_in_grid]]
) {
    // Implement 7-card evaluator
    // Use lookup tables for performance
    uint2 hand = hole_cards[hand_id];
    
    // Combine with board cards
    uint all_cards[7];
    all_cards[0] = hand.x;
    all_cards[1] = hand.y;
    for (uint i = 0; i < num_board_cards; i++) {
        all_cards[2 + i] = board[i];
    }
    
    // Evaluate hand strength
    equity[hand_id] = evaluate_hand_strength(all_cards, num_board_cards + 2);
}
```

### Betting Abstractions

```swift
enum BettingAction {
    case fold
    case call
    case raise(amount: Float)
    
    static func createAbstraction(pot: Float, stack: Float) -> [BettingAction] {
        return [
            .fold,
            .call,
            .raise(amount: pot * 0.5),  // Half pot
            .raise(amount: pot * 0.75), // 3/4 pot
            .raise(amount: pot * 1.0),  // Pot
        ]
    }
}
```

## Next Steps

1. **Profile your specific use case** - Different poker games have different bottlenecks
2. **Implement hand abstractions** - Group similar hands to reduce state space
3. **Add disk-based storage** - For large game trees that exceed memory
4. **Implement parallelized Monte Carlo** - Sample game trees efficiently
5. **Add real-time solving** - Respond to opponent actions dynamically

## Resources

- [Metal Programming Guide](https://developer.apple.com/metal/)
- [Metal Shading Language Specification](https://developer.apple.com/metal/Metal-Shading-Language-Specification.pdf)
- [Regret Minimization in Games](http://modelai.gettysburg.edu/2013/cfr/cfr.pdf)
- [Deep CFR Paper](https://arxiv.org/abs/1811.00164)
