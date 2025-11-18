import Metal
import Foundation

class CFRSolver {
    let device: MTLDevice
    let commandQueue: MTLCommandQueue
    
    // Compute pipeline states
    var computeStrategyPipeline: MTLComputePipelineState?
    var updateRegretsPipeline: MTLComputePipelineState?
    var accumulateStrategyPipeline: MTLComputePipelineState?
    var computeAveragePipeline: MTLComputePipelineState?
    
    // Game parameters
    let numInfoSets: Int
    let numActions: Int
    
    // Metal buffers
    var regretsBuffer: MTLBuffer?
    var strategiesBuffer: MTLBuffer?
    var cumulativeStrategiesBuffer: MTLBuffer?
    var counterfactualValuesBuffer: MTLBuffer?

    // Discounted CFR parameters
    private var currentIteration: UInt32 = 0
    private let gamma: Float = 3.0  // Discounting factor (wasm-postflop uses 3.0)
    
    init?(device: MTLDevice, commandQueue: MTLCommandQueue,
          numInfoSets: Int, numActions: Int = 3) {
        self.device = device
        self.commandQueue = commandQueue
        self.numInfoSets = numInfoSets
        self.numActions = numActions

        // Initialize pipelines
        let library: MTLLibrary
        if let defaultLibrary = device.makeDefaultLibrary() {
            library = defaultLibrary
        } else {
            // Compile from source if no default library
            guard let shaderURL = Bundle.module.url(forResource: "Shaders", withExtension: "metal"),
                  let shaderSource = try? String(contentsOf: shaderURL, encoding: .utf8) else {
                print("Failed to load Metal shader source")
                return nil
            }

            do {
                library = try device.makeLibrary(source: shaderSource, options: nil)
            } catch {
                print("Failed to compile Metal library: \(error)")
                return nil
            }
        }
        
        // Create compute pipeline states
        do {
            if let function = library.makeFunction(name: "compute_strategy") {
                computeStrategyPipeline = try device.makeComputePipelineState(function: function)
            }
            if let function = library.makeFunction(name: "update_regrets") {
                updateRegretsPipeline = try device.makeComputePipelineState(function: function)
            }
            if let function = library.makeFunction(name: "accumulate_strategy") {
                accumulateStrategyPipeline = try device.makeComputePipelineState(function: function)
            }
            if let function = library.makeFunction(name: "compute_average_strategy") {
                computeAveragePipeline = try device.makeComputePipelineState(function: function)
            }
        } catch {
            print("Failed to create pipeline states: \(error)")
            return nil
        }
        
        // Allocate GPU buffers
        let bufferSize = numInfoSets * numActions * MemoryLayout<Float>.stride
        
        regretsBuffer = device.makeBuffer(length: bufferSize, options: .storageModeShared)
        strategiesBuffer = device.makeBuffer(length: bufferSize, options: .storageModeShared)
        cumulativeStrategiesBuffer = device.makeBuffer(length: bufferSize, options: .storageModeShared)
        counterfactualValuesBuffer = device.makeBuffer(length: bufferSize, options: .storageModeShared)
        
        // Initialize buffers to zero
        if let regrets = regretsBuffer?.contents().bindMemory(to: Float.self, 
                                                               capacity: numInfoSets * numActions) {
            for i in 0..<(numInfoSets * numActions) {
                regrets[i] = 0.0
            }
        }
        
        if let cumulative = cumulativeStrategiesBuffer?.contents().bindMemory(to: Float.self,
                                                                              capacity: numInfoSets * numActions) {
            for i in 0..<(numInfoSets * numActions) {
                cumulative[i] = 0.0
            }
        }
        
        print("CFR Solver initialized with \(numInfoSets) info sets and \(numActions) actions")
    }
    
    func computeStrategies() {
        guard let pipeline = computeStrategyPipeline,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeComputeCommandEncoder(),
              let regretsBuffer = regretsBuffer,
              let strategiesBuffer = strategiesBuffer else {
            print("Failed to create compute command")
            return
        }
        
        encoder.setComputePipelineState(pipeline)
        encoder.setBuffer(regretsBuffer, offset: 0, index: 0)
        encoder.setBuffer(strategiesBuffer, offset: 0, index: 1)
        
        var numActionsVar = UInt32(numActions)
        encoder.setBytes(&numActionsVar, length: MemoryLayout<UInt32>.stride, index: 2)
        
        // Configure thread execution
        let threadsPerGrid = MTLSize(width: numInfoSets, height: 1, depth: 1)
        let maxThreadsPerThreadgroup = pipeline.maxTotalThreadsPerThreadgroup
        let threadsPerThreadgroup = MTLSize(width: min(maxThreadsPerThreadgroup, numInfoSets), 
                                           height: 1, depth: 1)
        
        encoder.dispatchThreads(threadsPerGrid, threadsPerThreadgroup: threadsPerThreadgroup)
        encoder.endEncoding()
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
    }
    
    func runIteration(reachProbability: Float = 1.0) {
        currentIteration += 1

        // Strategy reset every power of 4 (wasm-postflop approach)
        if currentIteration.nonzeroBitCount == 1 && currentIteration >= 4 {
            resetCumulativeStrategy()
        }

        // Compute discount factor for Discounted CFR
        let discount = computeDiscount()

        // 1. Compute current strategies from regrets
        computeStrategies()

        // 2. Compute counterfactual values (simplified placeholder)
        // In real implementation, this would traverse the game tree
        computePlaceholderCounterfactualValues()

        // 3. Update regrets with discounting
        updateRegrets(reachProbability: reachProbability, discount: discount)

        // 4. Accumulate strategy
        accumulateStrategy(reachProbability: reachProbability)
    }

    private func computeDiscount() -> Float {
        let t = Float(currentIteration)
        return pow(t / (t + 1.0), gamma)
    }

    private func resetCumulativeStrategy() {
        guard let buffer = cumulativeStrategiesBuffer?.contents()
            .bindMemory(to: Float.self, capacity: numInfoSets * numActions) else {
            return
        }

        // Zero out cumulative strategies
        for i in 0..<(numInfoSets * numActions) {
            buffer[i] = 0.0
        }
    }

    func getCurrentIteration() -> UInt32 {
        return currentIteration
    }
    
    private func computePlaceholderCounterfactualValues() {
        // Placeholder: In real implementation, compute actual counterfactual values
        guard let buffer = counterfactualValuesBuffer?.contents()
            .bindMemory(to: Float.self, capacity: numInfoSets * numActions) else {
            return
        }
        
        for i in 0..<(numInfoSets * numActions) {
            buffer[i] = Float.random(in: -1.0...1.0)
        }
    }
    
    private func updateRegrets(reachProbability: Float, discount: Float) {
        guard let pipeline = updateRegretsPipeline,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeComputeCommandEncoder(),
              let regretsBuffer = regretsBuffer,
              let cfValuesBuffer = counterfactualValuesBuffer,
              let strategiesBuffer = strategiesBuffer else {
            return
        }

        encoder.setComputePipelineState(pipeline)
        encoder.setBuffer(regretsBuffer, offset: 0, index: 0)
        encoder.setBuffer(cfValuesBuffer, offset: 0, index: 1)
        encoder.setBuffer(strategiesBuffer, offset: 0, index: 2)

        var reachProb = reachProbability
        encoder.setBytes(&reachProb, length: MemoryLayout<Float>.stride, index: 3)

        var numActionsVar = UInt32(numActions)
        encoder.setBytes(&numActionsVar, length: MemoryLayout<UInt32>.stride, index: 4)

        var discountVar = discount
        encoder.setBytes(&discountVar, length: MemoryLayout<Float>.stride, index: 5)
        
        let threadsPerGrid = MTLSize(width: numInfoSets, height: 1, depth: 1)
        let maxThreads = pipeline.maxTotalThreadsPerThreadgroup
        let threadsPerThreadgroup = MTLSize(width: min(maxThreads, numInfoSets), height: 1, depth: 1)
        
        encoder.dispatchThreads(threadsPerGrid, threadsPerThreadgroup: threadsPerThreadgroup)
        encoder.endEncoding()
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
    }
    
    private func accumulateStrategy(reachProbability: Float) {
        guard let pipeline = accumulateStrategyPipeline,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeComputeCommandEncoder(),
              let strategiesBuffer = strategiesBuffer,
              let cumulativeBuffer = cumulativeStrategiesBuffer else {
            return
        }
        
        encoder.setComputePipelineState(pipeline)
        encoder.setBuffer(strategiesBuffer, offset: 0, index: 0)
        encoder.setBuffer(cumulativeBuffer, offset: 0, index: 1)
        
        var reachProb = reachProbability
        encoder.setBytes(&reachProb, length: MemoryLayout<Float>.stride, index: 2)
        
        var numActionsVar = UInt32(numActions)
        encoder.setBytes(&numActionsVar, length: MemoryLayout<UInt32>.stride, index: 3)
        
        let threadsPerGrid = MTLSize(width: numInfoSets, height: 1, depth: 1)
        let maxThreads = pipeline.maxTotalThreadsPerThreadgroup
        let threadsPerThreadgroup = MTLSize(width: min(maxThreads, numInfoSets), height: 1, depth: 1)
        
        encoder.dispatchThreads(threadsPerGrid, threadsPerThreadgroup: threadsPerThreadgroup)
        encoder.endEncoding()
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
    }
    
    func getAverageStrategy() -> [Float] {
        guard let pipeline = computeAveragePipeline,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let encoder = commandBuffer.makeComputeCommandEncoder(),
              let cumulativeBuffer = cumulativeStrategiesBuffer,
              let strategiesBuffer = strategiesBuffer else {
            return []
        }
        
        encoder.setComputePipelineState(pipeline)
        encoder.setBuffer(cumulativeBuffer, offset: 0, index: 0)
        encoder.setBuffer(strategiesBuffer, offset: 0, index: 1)
        
        var numActionsVar = UInt32(numActions)
        encoder.setBytes(&numActionsVar, length: MemoryLayout<UInt32>.stride, index: 2)
        
        let threadsPerGrid = MTLSize(width: numInfoSets, height: 1, depth: 1)
        let maxThreads = pipeline.maxTotalThreadsPerThreadgroup
        let threadsPerThreadgroup = MTLSize(width: min(maxThreads, numInfoSets), height: 1, depth: 1)
        
        encoder.dispatchThreads(threadsPerGrid, threadsPerThreadgroup: threadsPerThreadgroup)
        encoder.endEncoding()
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()

        // Read back results
        let buffer = strategiesBuffer.contents()
            .bindMemory(to: Float.self, capacity: numInfoSets * numActions)

        return Array(UnsafeBufferPointer(start: buffer, count: numInfoSets * numActions))
    }
}
