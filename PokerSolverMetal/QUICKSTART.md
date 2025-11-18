# Quick Start Guide

Get your Metal poker solver running in 5 minutes!

## Prerequisites

- Mac with Apple Silicon (M1, M2, M3, or M4)
- macOS 13.0 or later
- Xcode Command Line Tools

Install Command Line Tools if needed:
```bash
xcode-select --install
```

## Installation

### Option 1: Quick Setup (Recommended)

```bash
# Navigate to project directory
cd PokerSolverMetal

# Run setup script
./setup.sh

# Run the solver
make run-release
```

### Option 2: Manual Setup

```bash
# Build
swift build -c release

# Run
swift run -c release
```

## What You'll See

```
Poker Solver - Metal/Apple Silicon Edition
==========================================

Metal initialized successfully on: Apple M3 Pro
Max threads per threadgroup: 1024

Testing: Small (100 info sets)
--------------------------------------------------
CFR Solver initialized with 100 info sets and 3 actions
CFR Iterations:
  Total time: 0.12s
  Iterations: 1000
  Speed: 8333 iter/s
  Time per iteration: 0.12ms

Strategy computed for 100 info sets
```

## Understanding the Output

### Benchmarks

The solver tests 4 problem sizes:

1. **Small (100 info sets)** - Quick test, ~5,000-10,000 iter/s
2. **Medium (1,000 info sets)** - Typical toy game, ~3,000-6,000 iter/s
3. **Large (10,000 info sets)** - Small real game, ~500-1,500 iter/s
4. **XLarge (50,000 info sets)** - Medium real game, ~100-500 iter/s

### Performance Metrics

- **Total time**: Wall clock time for all iterations
- **Iterations**: Number of CFR iterations completed
- **Speed**: Iterations per second (higher is better)
- **Time per iteration**: Average time for one CFR iteration (lower is better)

### What's Fast?

For reference on M3 Pro:
- 10,000+ iter/s = Excellent (small problems)
- 1,000+ iter/s = Very good (medium problems)
- 100+ iter/s = Good (large problems)
- 10+ iter/s = Acceptable (very large problems)

## Customizing

### Change Problem Size

Edit `Sources/main.swift`:

```swift
let testConfigs = [
    (name: "My Test", infoSets: 5000, iterations: 2000),
]
```

### Adjust Actions

Edit `CFRSolver` initialization:

```swift
CFRSolver(device: device,
          commandQueue: commandQueue,
          numInfoSets: 1000,
          numActions: 5)  // Change from 3 to 5
```

### Modify Shaders

Edit `Sources/Shaders.metal` to change GPU compute kernels.

After editing, rebuild:
```bash
swift build -c release
```

## Common Commands

```bash
# Build optimized version
make release

# Run with full optimization
make run-release

# Clean build artifacts
make clean

# Show system info
make info

# Install to /usr/local/bin
sudo make install
```

## Troubleshooting

### "Metal is not supported"

**Problem**: No Metal-capable GPU found

**Solution**: Ensure you're on Apple Silicon Mac. Check with:
```bash
system_profiler SPDisplaysDataType | grep "Chipset Model"
```

### "Failed to load Metal library"

**Problem**: Shader compilation failed

**Solution**: 
1. Check `Sources/Shaders.metal` for syntax errors
2. Rebuild: `swift build -c release`
3. Check Xcode if available

### Slow Performance

**Possible causes**:
1. Running in Debug mode (use `make run-release`)
2. Low Power Mode enabled
3. Other apps using GPU
4. Thermal throttling

**Solutions**:
```bash
# Ensure release build
swift build -c release

# Check if GPU is being used
# Should show low idle percentage
sudo powermetrics --samplers gpu_power -i 1000 -n 1
```

### Memory Errors

**Problem**: Allocation failures for large problems

**Solution**: Reduce problem size or use disk-based storage

```swift
// For very large games, implement chunked processing
let chunkSize = 10000
for chunk in 0..<(numInfoSets / chunkSize) {
    processChunk(chunk * chunkSize, chunkSize)
}
```

## Next Steps

### 1. Benchmark Your Hardware

```bash
make run-release
```

Note your performance numbers - these are your baselines.

### 2. Compare with WebGPU

If you have the WebGPU version:
```bash
# In WebGPU project
npm run benchmark

# Compare results
# Metal should be 20-75% faster
```

### 3. Implement Real Poker

See `ADVANCED.md` for:
- Hand evaluation
- Range vs range computation
- Betting abstractions
- Card abstractions

### 4. Profile with Xcode

```bash
# Generate Xcode project
swift package generate-xcodeproj

# Open in Xcode
open PokerSolverMetal.xcodeproj

# Product > Profile > Metal System Trace
```

### 5. Optimize Further

- Read `ADVANCED.md` for optimization techniques
- Implement CFR+ for faster convergence
- Add Monte Carlo sampling
- Use threadgroup memory

## Learning Resources

### Metal Programming
- [Metal Programming Guide](https://developer.apple.com/metal/)
- [Metal Best Practices Guide](https://developer.apple.com/documentation/metal/performance_tuning)
- [Metal Shading Language Spec](https://developer.apple.com/metal/Metal-Shading-Language-Specification.pdf)

### CFR Algorithms
- [Original CFR Paper](http://modelai.gettysburg.edu/2013/cfr/cfr.pdf)
- [CFR+ Paper](https://arxiv.org/abs/1407.5042)
- [Deep CFR](https://arxiv.org/abs/1811.00164)

### Swift & GPU Computing
- [Swift Programming Guide](https://docs.swift.org/swift-book/)
- [Accelerate Framework](https://developer.apple.com/documentation/accelerate)
- [Metal Performance Shaders](https://developer.apple.com/documentation/metalperformanceshaders)

## Support

Issues? Questions?

1. Check `README.md` for detailed documentation
2. See `COMPARISON.md` for WebGPU vs Metal info
3. Read `ADVANCED.md` for optimization help

## What's Working

✅ Metal initialization and GPU detection  
✅ Basic CFR algorithm with regret matching  
✅ GPU-accelerated strategy computation  
✅ Parallel regret updates  
✅ Strategy accumulation  
✅ Performance benchmarking  
✅ Multiple problem sizes

## What's Not Implemented Yet

❌ Full game tree traversal  
❌ Real poker hand evaluation  
❌ Range vs range computations  
❌ Betting abstractions  
❌ Card abstractions  
❌ Persistent storage

These are left as exercises - see `ADVANCED.md` for implementation guides!

---

Happy solving! 🃏⚡️
