import Foundation
import Metal

/// GPU-accelerated CFR engine using Metal
/// Accelerates regret matching and strategy updates on the GPU
class MetalCFREngine {

    // MARK: - Metal Resources

    private let device: MTLDevice
    private let commandQueue: MTLCommandQueue
    private let library: MTLLibrary

    // Compute pipelines
    private let computeStrategyPipeline: MTLComputePipelineState
    private let updateRegretsPipeline: MTLComputePipelineState
    private let accumulateStrategyPipeline: MTLComputePipelineState
    private let computeAverageStrategyPipeline: MTLComputePipelineState

    // GPU Buffers
    private var regretsBuffer: MTLBuffer?
    private var strategiesBuffer: MTLBuffer?
    private var cumulativeStrategiesBuffer: MTLBuffer?

    // Buffer sizing
    private var maxInfoSets: Int = 100000  // Start with 100K info sets
    private var maxActionsPerInfoSet: Int = 4  // Draw: 0,1,2,3 cards
    private var currentInfoSetCount: Int = 0

    // Index mapping: InfoSet -> GPU buffer index
    private var infoSetToIndex: [String: Int] = [:]
    private var indexToInfoSet: [Int: String] = [:]

    // MARK: - Initialization

    init?() {
        // Get Metal device
        guard let device = MTLCreateSystemDefaultDevice() else {
            print("ERROR: Metal is not supported on this device")
            return nil
        }
        self.device = device

        // Create command queue
        guard let commandQueue = device.makeCommandQueue() else {
            print("ERROR: Failed to create Metal command queue")
            return nil
        }
        self.commandQueue = commandQueue

        // Load shader library - try multiple methods
        var library: MTLLibrary?

        // Method 1: Try default library (works in Xcode)
        library = device.makeDefaultLibrary()

        // Method 2: Try loading from source file if default fails
        if library == nil {
            // Try to find Shaders.metal in bundle resources
            if let shaderPath = Bundle.main.path(forResource: "Shaders", ofType: "metal") {
                do {
                    let shaderSource = try String(contentsOfFile: shaderPath, encoding: .utf8)
                    library = try device.makeLibrary(source: shaderSource, options: nil)
                    print("Loaded Metal library from source file")
                } catch {
                    print("ERROR: Failed to compile Metal library from source: \(error)")
                }
            }
        }

        // Method 3: Compile from embedded source string as fallback
        if library == nil {
            let shaderSource = Self.embeddedShaderSource
            do {
                library = try device.makeLibrary(source: shaderSource, options: nil)
                print("Loaded Metal library from embedded source")
            } catch {
                print("ERROR: Failed to compile embedded Metal library: \(error)")
                return nil
            }
        }

        guard let finalLibrary = library else {
            print("ERROR: Failed to load Metal library by any method")
            return nil
        }
        self.library = finalLibrary

        // Create compute pipelines
        do {
            guard let computeStrategyFunction = finalLibrary.makeFunction(name: "compute_strategy") else {
                print("ERROR: Failed to load compute_strategy function")
                return nil
            }
            self.computeStrategyPipeline = try device.makeComputePipelineState(function: computeStrategyFunction)

            guard let updateRegretsFunction = finalLibrary.makeFunction(name: "update_regrets") else {
                print("ERROR: Failed to load update_regrets function")
                return nil
            }
            self.updateRegretsPipeline = try device.makeComputePipelineState(function: updateRegretsFunction)

            guard let accumulateStrategyFunction = finalLibrary.makeFunction(name: "accumulate_strategy") else {
                print("ERROR: Failed to load accumulate_strategy function")
                return nil
            }
            self.accumulateStrategyPipeline = try device.makeComputePipelineState(function: accumulateStrategyFunction)

            guard let computeAverageStrategyFunction = finalLibrary.makeFunction(name: "compute_average_strategy") else {
                print("ERROR: Failed to load compute_average_strategy function")
                return nil
            }
            self.computeAverageStrategyPipeline = try device.makeComputePipelineState(function: computeAverageStrategyFunction)

        } catch {
            print("ERROR: Failed to create compute pipeline states: \(error)")
            return nil
        }

        // Allocate GPU buffers
        allocateBuffers()

        print("MetalCFREngine initialized successfully")
        print("  Device: \(device.name)")
        print("  Max buffer length: \(device.maxBufferLength / 1_000_000) MB")
        print("  Max threads per threadgroup: \(computeStrategyPipeline.maxTotalThreadsPerThreadgroup)")
    }

    // MARK: - Buffer Management

    private func allocateBuffers() {
        let bufferSize = maxInfoSets * maxActionsPerInfoSet * MemoryLayout<Float>.stride

        // Allocate regrets buffer (initialized to 0)
        regretsBuffer = device.makeBuffer(length: bufferSize, options: .storageModeShared)
        if let buffer = regretsBuffer {
            // Zero-initialize
            memset(buffer.contents(), 0, bufferSize)
        }

        // Allocate strategies buffer (initialized to uniform)
        strategiesBuffer = device.makeBuffer(length: bufferSize, options: .storageModeShared)

        // Allocate cumulative strategies buffer (initialized to 0)
        cumulativeStrategiesBuffer = device.makeBuffer(length: bufferSize, options: .storageModeShared)
        if let buffer = cumulativeStrategiesBuffer {
            // Zero-initialize
            memset(buffer.contents(), 0, bufferSize)
        }

        print("Allocated GPU buffers: \(bufferSize / 1_000_000) MB each")
    }

    // Get or create index for an info set
    func getIndex(for infoSetKey: String) -> Int {
        if let existingIndex = infoSetToIndex[infoSetKey] {
            return existingIndex
        }

        // Create new index
        let newIndex = currentInfoSetCount
        infoSetToIndex[infoSetKey] = newIndex
        indexToInfoSet[newIndex] = infoSetKey
        currentInfoSetCount += 1

        // Check if we need to resize buffers
        if currentInfoSetCount > maxInfoSets {
            print("WARNING: Info set count (\(currentInfoSetCount)) exceeds buffer capacity (\(maxInfoSets))")
            // TODO: Implement buffer resizing
        }

        return newIndex
    }

    // MARK: - GPU Operations

    /// Compute strategy from regrets using regret matching (GPU-accelerated)
    func computeStrategy(infoSetIndex: Int, numActions: Int) -> [Float] {
        guard let commandBuffer = commandQueue.makeCommandBuffer(),
              let computeEncoder = commandBuffer.makeComputeCommandEncoder(),
              let regretsBuffer = regretsBuffer,
              let strategiesBuffer = strategiesBuffer else {
            print("ERROR: Failed to create command buffer or encoder")
            return Array(repeating: 1.0 / Float(numActions), count: numActions)
        }

        computeEncoder.setComputePipelineState(computeStrategyPipeline)
        computeEncoder.setBuffer(regretsBuffer, offset: 0, index: 0)
        computeEncoder.setBuffer(strategiesBuffer, offset: 0, index: 1)

        var numActionsVar = UInt32(numActions)
        computeEncoder.setBytes(&numActionsVar, length: MemoryLayout<UInt32>.size, index: 2)

        // Dispatch single threadgroup for this info set
        let threadsPerGrid = MTLSize(width: 1, height: 1, depth: 1)
        let threadsPerThreadgroup = MTLSize(width: 1, height: 1, depth: 1)

        computeEncoder.dispatchThreadgroups(threadsPerGrid, threadsPerThreadgroup: threadsPerThreadgroup)
        computeEncoder.endEncoding()

        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()

        // Read back strategy
        let baseOffset = infoSetIndex * maxActionsPerInfoSet * MemoryLayout<Float>.stride
        let strategyPointer = strategiesBuffer.contents().advanced(by: baseOffset).assumingMemoryBound(to: Float.self)

        return Array(UnsafeBufferPointer(start: strategyPointer, count: numActions))
    }

    /// Update regrets for all info sets (GPU-accelerated batch update)
    func batchUpdateRegrets(updates: [(infoSetIndex: Int, actionValues: [Float], currentStrategy: [Float], reachProb: Float)]) {
        guard !updates.isEmpty,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let computeEncoder = commandBuffer.makeComputeCommandEncoder(),
              let regretsBuffer = regretsBuffer else {
            return
        }

        // For simplicity, process updates sequentially on GPU
        // In production, this could be further parallelized

        for update in updates {
            let numActions = update.actionValues.count

            // Create temporary buffers for action values and current strategy
            guard let actionValuesBuffer = device.makeBuffer(bytes: update.actionValues,
                                                             length: numActions * MemoryLayout<Float>.stride,
                                                             options: .storageModeShared),
                  let currentStrategyBuffer = device.makeBuffer(bytes: update.currentStrategy,
                                                                length: numActions * MemoryLayout<Float>.stride,
                                                                options: .storageModeShared) else {
                continue
            }

            computeEncoder.setComputePipelineState(updateRegretsPipeline)
            computeEncoder.setBuffer(regretsBuffer, offset: 0, index: 0)
            computeEncoder.setBuffer(actionValuesBuffer, offset: 0, index: 1)
            computeEncoder.setBuffer(currentStrategyBuffer, offset: 0, index: 2)

            var reachProb = update.reachProb
            computeEncoder.setBytes(&reachProb, length: MemoryLayout<Float>.size, index: 3)

            var numActionsVar = UInt32(numActions)
            computeEncoder.setBytes(&numActionsVar, length: MemoryLayout<UInt32>.size, index: 4)

            var discount: Float = 1.0  // Linear CFR (no discounting)
            computeEncoder.setBytes(&discount, length: MemoryLayout<Float>.size, index: 5)

            let threadsPerGrid = MTLSize(width: 1, height: 1, depth: 1)
            let threadsPerThreadgroup = MTLSize(width: 1, height: 1, depth: 1)

            computeEncoder.dispatchThreadgroups(threadsPerGrid, threadsPerThreadgroup: threadsPerThreadgroup)
        }

        computeEncoder.endEncoding()
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
    }

    /// Accumulate strategy for computing average strategy (GPU-accelerated)
    func accumulateStrategy(infoSetIndex: Int, strategy: [Float], reachProb: Float) {
        guard let commandBuffer = commandQueue.makeCommandBuffer(),
              let computeEncoder = commandBuffer.makeComputeCommandEncoder(),
              let strategiesBuffer = strategiesBuffer,
              let cumulativeStrategiesBuffer = cumulativeStrategiesBuffer else {
            return
        }

        let numActions = strategy.count

        // Create temporary buffer for current strategy
        guard let currentStrategyBuffer = device.makeBuffer(bytes: strategy,
                                                            length: numActions * MemoryLayout<Float>.stride,
                                                            options: .storageModeShared) else {
            return
        }

        computeEncoder.setComputePipelineState(accumulateStrategyPipeline)
        computeEncoder.setBuffer(currentStrategyBuffer, offset: 0, index: 0)
        computeEncoder.setBuffer(cumulativeStrategiesBuffer, offset: 0, index: 1)

        var reachProbVar = reachProb
        computeEncoder.setBytes(&reachProbVar, length: MemoryLayout<Float>.size, index: 2)

        var numActionsVar = UInt32(numActions)
        computeEncoder.setBytes(&numActionsVar, length: MemoryLayout<Float>.size, index: 3)

        let threadsPerGrid = MTLSize(width: 1, height: 1, depth: 1)
        let threadsPerThreadgroup = MTLSize(width: 1, height: 1, depth: 1)

        computeEncoder.dispatchThreadgroups(threadsPerGrid, threadsPerThreadgroup: threadsPerThreadgroup)
        computeEncoder.endEncoding()

        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
    }

    // MARK: - Data Access

    /// Get regrets for an info set
    func getRegrets(infoSetIndex: Int, numActions: Int) -> [Float] {
        guard let regretsBuffer = regretsBuffer else {
            return Array(repeating: 0, count: numActions)
        }

        let baseOffset = infoSetIndex * maxActionsPerInfoSet * MemoryLayout<Float>.stride
        let regretsPointer = regretsBuffer.contents().advanced(by: baseOffset).assumingMemoryBound(to: Float.self)

        return Array(UnsafeBufferPointer(start: regretsPointer, count: numActions))
    }

    /// Set regrets for an info set
    func setRegrets(infoSetIndex: Int, regrets: [Float]) {
        guard let regretsBuffer = regretsBuffer else { return }

        let baseOffset = infoSetIndex * maxActionsPerInfoSet * MemoryLayout<Float>.stride
        let regretsPointer = regretsBuffer.contents().advanced(by: baseOffset).assumingMemoryBound(to: Float.self)

        for (i, regret) in regrets.enumerated() {
            regretsPointer[i] = regret
        }
    }

    /// Get cumulative strategy for an info set
    func getCumulativeStrategy(infoSetIndex: Int, numActions: Int) -> [Float] {
        guard let cumulativeStrategiesBuffer = cumulativeStrategiesBuffer else {
            return Array(repeating: 0, count: numActions)
        }

        let baseOffset = infoSetIndex * maxActionsPerInfoSet * MemoryLayout<Float>.stride
        let strategyPointer = cumulativeStrategiesBuffer.contents().advanced(by: baseOffset).assumingMemoryBound(to: Float.self)

        return Array(UnsafeBufferPointer(start: strategyPointer, count: numActions))
    }

    /// Get average strategy (normalized cumulative strategy)
    func getAverageStrategy(infoSetIndex: Int, numActions: Int) -> [Float] {
        let cumStrategy = getCumulativeStrategy(infoSetIndex: infoSetIndex, numActions: numActions)
        let sum = cumStrategy.reduce(0, +)

        if sum > 0 {
            return cumStrategy.map { $0 / sum }
        } else {
            return Array(repeating: 1.0 / Float(numActions), count: numActions)
        }
    }

    // MARK: - Statistics

    func printStatistics() {
        print("=== MetalCFREngine Statistics ===")
        print("Info sets tracked: \(currentInfoSetCount)")
        print("Max info sets capacity: \(maxInfoSets)")
        print("GPU memory used: ~\(currentInfoSetCount * maxActionsPerInfoSet * MemoryLayout<Float>.stride * 3 / 1_000_000) MB")
    }

    // MARK: - Embedded Shader Source

    private static let embeddedShaderSource = """
    #include <metal_stdlib>
    using namespace metal;

    // Compute regret matching strategy from regrets
    kernel void compute_strategy(
        device const float* regrets [[buffer(0)]],
        device float* strategies [[buffer(1)]],
        constant uint& num_actions [[buffer(2)]],
        uint info_set_id [[thread_position_in_grid]]
    ) {
        uint base_idx = info_set_id * num_actions;

        // Calculate sum of positive regrets
        float regret_sum = 0.0;
        for (uint a = 0; a < num_actions; a++) {
            float regret = regrets[base_idx + a];
            regret_sum += max(regret, 0.0f);
        }

        // Compute strategy using regret matching
        if (regret_sum > 0.0) {
            for (uint a = 0; a < num_actions; a++) {
                float regret = regrets[base_idx + a];
                strategies[base_idx + a] = max(regret, 0.0f) / regret_sum;
            }
        } else {
            // Uniform strategy if no positive regrets
            float uniform_prob = 1.0 / float(num_actions);
            for (uint a = 0; a < num_actions; a++) {
                strategies[base_idx + a] = uniform_prob;
            }
        }
    }

    // Update regrets based on counterfactual values (Discounted CFR)
    kernel void update_regrets(
        device float* regrets [[buffer(0)]],
        device const float* counterfactual_values [[buffer(1)]],
        device const float* current_strategy [[buffer(2)]],
        constant float& reach_probability [[buffer(3)]],
        constant uint& num_actions [[buffer(4)]],
        constant float& discount [[buffer(5)]],
        uint info_set_id [[thread_position_in_grid]]
    ) {
        uint base_idx = info_set_id * num_actions;

        // Calculate expected value under current strategy
        float expected_value = 0.0;
        for (uint a = 0; a < num_actions; a++) {
            expected_value += current_strategy[base_idx + a] *
                             counterfactual_values[base_idx + a];
        }

        // Update regrets with discounting (Discounted CFR formula)
        for (uint a = 0; a < num_actions; a++) {
            float action_value = counterfactual_values[base_idx + a];
            float regret = action_value - expected_value;

            // Discounted CFR: regret[t+1] = (regret[t] * discount) + new_regret
            regrets[base_idx + a] = (regrets[base_idx + a] * discount) +
                                    (reach_probability * regret);
        }
    }

    // Accumulate strategy for average strategy computation
    kernel void accumulate_strategy(
        device const float* current_strategy [[buffer(0)]],
        device float* cumulative_strategy [[buffer(1)]],
        constant float& reach_probability [[buffer(2)]],
        constant uint& num_actions [[buffer(3)]],
        uint info_set_id [[thread_position_in_grid]]
    ) {
        uint base_idx = info_set_id * num_actions;

        for (uint a = 0; a < num_actions; a++) {
            cumulative_strategy[base_idx + a] +=
                reach_probability * current_strategy[base_idx + a];
        }
    }

    // Compute average strategy from cumulative strategy
    kernel void compute_average_strategy(
        device const float* cumulative_strategy [[buffer(0)]],
        device float* average_strategy [[buffer(1)]],
        constant uint& num_actions [[buffer(2)]],
        uint info_set_id [[thread_position_in_grid]]
    ) {
        uint base_idx = info_set_id * num_actions;

        // Calculate sum of cumulative strategy
        float strategy_sum = 0.0;
        for (uint a = 0; a < num_actions; a++) {
            strategy_sum += cumulative_strategy[base_idx + a];
        }

        // Normalize to get average strategy
        if (strategy_sum > 0.0) {
            for (uint a = 0; a < num_actions; a++) {
                average_strategy[base_idx + a] =
                    cumulative_strategy[base_idx + a] / strategy_sum;
            }
        } else {
            // Uniform strategy if no data
            float uniform_prob = 1.0 / float(num_actions);
            for (uint a = 0; a < num_actions; a++) {
                average_strategy[base_idx + a] = uniform_prob;
            }
        }
    }
    """
}
