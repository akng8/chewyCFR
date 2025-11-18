import Metal
import Foundation

class MetalPokerSolver {
    let device: MTLDevice
    let commandQueue: MTLCommandQueue
    let library: MTLLibrary
    
    init?() {
        // Get the default Metal device (Apple Silicon GPU)
        guard let device = MTLCreateSystemDefaultDevice() else {
            print("Metal is not supported on this device")
            return nil
        }
        self.device = device
        
        // Create command queue
        guard let commandQueue = device.makeCommandQueue() else {
            print("Failed to create command queue")
            return nil
        }
        self.commandQueue = commandQueue
        
        // Load Metal library (shaders)
        guard let library = device.makeDefaultLibrary() else {
            print("Failed to load Metal library")
            return nil
        }
        self.library = library
        
        print("Metal initialized successfully on: \(device.name)")
        print("Max threads per threadgroup: \(device.maxThreadsPerThreadgroup)")
    }
    
    func createComputePipeline(functionName: String) -> MTLComputePipelineState? {
        guard let function = library.makeFunction(name: functionName) else {
            print("Failed to find function: \(functionName)")
            return nil
        }
        
        do {
            let pipelineState = try device.makeComputePipelineState(function: function)
            return pipelineState
        } catch {
            print("Failed to create pipeline state: \(error)")
            return nil
        }
    }
}

// Benchmark helper
func benchmark(name: String, iterations: Int, block: () -> Void) {
    let start = Date()
    block()
    let duration = Date().timeIntervalSince(start)
    let iterationsPerSecond = Double(iterations) / duration
    
    print("\(name):")
    print("  Total time: \(String(format: "%.2f", duration))s")
    print("  Iterations: \(iterations)")
    print("  Speed: \(String(format: "%.0f", iterationsPerSecond)) iter/s")
    print("  Time per iteration: \(String(format: "%.2f", duration * 1000 / Double(iterations)))ms")
    print()
}

// Main entry point
print("Poker Solver - Metal/Apple Silicon Edition")
print("==========================================\n")

guard let metalSolver = MetalPokerSolver() else {
    print("Failed to initialize Metal solver")
    exit(1)
}

print("\nMetal initialized successfully!\n")

// Test different problem sizes
let testConfigs = [
    (name: "Small (100 info sets)", infoSets: 100, iterations: 1000),
    (name: "Medium (1000 info sets)", infoSets: 1000, iterations: 1000),
    (name: "Large (10000 info sets)", infoSets: 10000, iterations: 500),
    (name: "XLarge (50000 info sets)", infoSets: 50000, iterations: 100),
]

for config in testConfigs {
    print("Testing: \(config.name)")
    print(String(repeating: "-", count: 50))
    
    guard let solver = CFRSolver(device: metalSolver.device,
                                 commandQueue: metalSolver.commandQueue,
                                 numInfoSets: config.infoSets,
                                 numActions: 3) else {
        print("Failed to create CFR solver")
        continue
    }
    
    benchmark(name: "CFR Iterations", iterations: config.iterations) {
        for _ in 0..<config.iterations {
            solver.runIteration()
        }
    }
    
    // Get final strategy
    let strategy = solver.getAverageStrategy()
    print("Strategy computed for \(strategy.count / 3) info sets")
    print()
}

print("Benchmarking complete!")
print("\nNote: This is a simplified CFR implementation.")
print("For production use, you'd need to:")
print("  - Implement full game tree traversal")
print("  - Add hand equity calculations")
print("  - Implement range vs range computations")
print("  - Add betting abstractions")
print("  - Implement card abstraction for post-flop play")
