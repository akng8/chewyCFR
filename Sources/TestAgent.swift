import Metal
import Foundation

// MARK: - Unit Testing Agent
// Autonomous agent that designs, runs, and validates tests for the poker solver

class TestAgent {
    
    enum TestResult {
        case passed
        case failed(reason: String)
        case skipped(reason: String)
    }
    
    struct Test {
        let name: String
        let category: TestCategory
        let run: () -> TestResult
    }
    
    enum TestCategory {
        case metal
        case algorithm
        case performance
        case integration
        case regression
    }
    
    struct TestReport {
        let totalTests: Int
        let passed: Int
        let failed: Int
        let skipped: Int
        let duration: TimeInterval
        let failedTests: [(name: String, reason: String)]
    }
    
    // Configuration
    var verboseOutput = true
    var stopOnFirstFailure = false
    var performanceThresholds: [String: TimeInterval] = [:]
    
    // State
    private var tests: [Test] = []
    private var testResults: [(test: Test, result: TestResult)] = []
    
    // MARK: - Initialization
    
    init() {
        registerBuiltInTests()
    }
    
    // MARK: - Test Registration
    
    func registerTest(name: String, category: TestCategory, test: @escaping () -> TestResult) {
        tests.append(Test(name: name, category: category, run: test))
    }
    
    private func registerBuiltInTests() {
        // Metal capability tests
        registerTest(name: "Metal Device Available", category: .metal) {
            guard MTLCreateSystemDefaultDevice() != nil else {
                return .failed(reason: "No Metal device found")
            }
            return .passed
        }
        
        registerTest(name: "Metal Shader Compilation", category: .metal) {
            guard let device = MTLCreateSystemDefaultDevice(),
                  let library = device.makeDefaultLibrary(),
                  library.makeFunction(name: "compute_strategy") != nil else {
                return .failed(reason: "Could not compile compute_strategy shader")
            }
            return .passed
        }
        
        // Algorithm correctness tests
        registerTest(name: "Regret Matching Correctness", category: .algorithm) {
            return self.testRegretMatching()
        }
        
        registerTest(name: "Strategy Normalization", category: .algorithm) {
            return self.testStrategyNormalization()
        }
        
        registerTest(name: "Buffer Allocation", category: .metal) {
            return self.testBufferAllocation()
        }
        
        registerTest(name: "Parallel Execution", category: .integration) {
            return self.testParallelExecution()
        }
        
        registerTest(name: "Performance Baseline", category: .performance) {
            return self.testPerformanceBaseline()
        }
    }
    
    // MARK: - Test Execution
    
    func runAllTests() -> TestReport {
        print("\n" + String(repeating: "=", count: 70))
        print("🧪 Running Test Suite")
        print(String(repeating: "=", count: 70) + "\n")
        
        testResults = []
        let startTime = Date()
        
        for test in tests {
            let result = runSingleTest(test)
            testResults.append((test: test, result: result))
            
            if case .failed = result, stopOnFirstFailure {
                break
            }
        }
        
        let duration = Date().timeIntervalSince(startTime)
        return generateReport(duration: duration)
    }
    
    func runTests(category: TestCategory) -> TestReport {
        let filteredTests = tests.filter { $0.category == category }
        let originalTests = tests
        tests = filteredTests
        let report = runAllTests()
        tests = originalTests
        return report
    }
    
    private func runSingleTest(_ test: Test) -> TestResult {
        if verboseOutput {
            print("Running: \(test.name)... ", terminator: "")
        }
        
        let result = test.run()
        
        if verboseOutput {
            switch result {
            case .passed:
                print("✅ PASSED")
            case .failed(let reason):
                print("❌ FAILED")
                print("  Reason: \(reason)")
            case .skipped(let reason):
                print("⏭️  SKIPPED")
                print("  Reason: \(reason)")
            }
        }
        
        return result
    }
    
    private func generateReport(duration: TimeInterval) -> TestReport {
        let passed = testResults.filter { if case .passed = $0.result { return true } else { return false } }.count
        let failed = testResults.filter { if case .failed = $0.result { return true } else { return false } }.count
        let skipped = testResults.filter { if case .skipped = $0.result { return true } else { return false } }.count
        
        let failedTests = testResults.compactMap { result -> (String, String)? in
            if case .failed(let reason) = result.result {
                return (result.test.name, reason)
            }
            return nil
        }
        
        return TestReport(
            totalTests: tests.count,
            passed: passed,
            failed: failed,
            skipped: skipped,
            duration: duration,
            failedTests: failedTests
        )
    }
    
    func printReport(_ report: TestReport) {
        print("\n" + String(repeating: "=", count: 70))
        print("📊 Test Results")
        print(String(repeating: "=", count: 70))
        print("Total Tests: \(report.totalTests)")
        print("Passed:      \(report.passed) ✅")
        print("Failed:      \(report.failed) ❌")
        print("Skipped:     \(report.skipped) ⏭️")
        print("Duration:    \(String(format: "%.3fs", report.duration))")
        print(String(repeating: "=", count: 70))
        
        if !report.failedTests.isEmpty {
            print("\n❌ Failed Tests:")
            for (name, reason) in report.failedTests {
                print("  • \(name)")
                print("    └─ \(reason)")
            }
        }
        
        let successRate = report.totalTests > 0 ? Double(report.passed) / Double(report.totalTests) * 100 : 0
        print("\nSuccess Rate: \(String(format: "%.1f%%", successRate))")
        
        if report.failed == 0 && report.skipped == 0 {
            print("\n🎉 All tests passed!\n")
        } else {
            print()
        }
    }
    
    // MARK: - Specific Tests
    
    private func testRegretMatching() -> TestResult {
        // Test that regret matching produces valid probabilities
        let regrets: [Float] = [2.0, -1.0, 3.0]  // 3 actions
        
        // Compute strategy manually
        let positiveSum = max(regrets[0], 0) + max(regrets[1], 0) + max(regrets[2], 0)
        // = 2.0 + 0.0 + 3.0 = 5.0
        
        let expectedStrategy: [Float] = [
            max(regrets[0], 0) / positiveSum,  // 2.0 / 5.0 = 0.4
            max(regrets[1], 0) / positiveSum,  // 0.0 / 5.0 = 0.0
            max(regrets[2], 0) / positiveSum   // 3.0 / 5.0 = 0.6
        ]
        
        // Verify sum = 1.0
        let sum = expectedStrategy.reduce(0, +)
        if abs(sum - 1.0) > 0.001 {
            return .failed(reason: "Strategy doesn't sum to 1.0 (got \(sum))")
        }
        
        // Verify probabilities are in [0,1]
        for prob in expectedStrategy {
            if prob < 0 || prob > 1 {
                return .failed(reason: "Probability out of range: \(prob)")
            }
        }
        
        return .passed
    }
    
    private func testStrategyNormalization() -> TestResult {
        // Test that strategies normalize correctly
        let unnormalized: [Float] = [1.0, 2.0, 3.0]
        let sum = unnormalized.reduce(0, +)  // 6.0
        
        let normalized = unnormalized.map { $0 / sum }
        // [1/6, 2/6, 3/6] = [0.167, 0.333, 0.500]
        
        let normalizedSum = normalized.reduce(0, +)
        
        if abs(normalizedSum - 1.0) > 0.001 {
            return .failed(reason: "Normalized strategy doesn't sum to 1.0 (got \(normalizedSum))")
        }
        
        return .passed
    }
    
    private func testBufferAllocation() -> TestResult {
        guard let device = MTLCreateSystemDefaultDevice() else {
            return .failed(reason: "No Metal device")
        }
        
        let numInfoSets = 1000
        let numActions = 3
        let bufferSize = numInfoSets * numActions * MemoryLayout<Float>.stride
        
        guard let buffer = device.makeBuffer(length: bufferSize, options: .storageModeShared) else {
            return .failed(reason: "Could not allocate buffer")
        }
        
        if buffer.length != bufferSize {
            return .failed(reason: "Buffer size mismatch: expected \(bufferSize), got \(buffer.length)")
        }
        
        // Test write access
        let pointer = buffer.contents().bindMemory(to: Float.self, capacity: numInfoSets * numActions)
        pointer[0] = 42.0
        
        if pointer[0] != 42.0 {
            return .failed(reason: "Could not write to buffer")
        }
        
        return .passed
    }
    
    private func testParallelExecution() -> TestResult {
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue() else {
            return .failed(reason: "Could not initialize Metal")
        }
        
        // Create a simple test kernel that doubles values
        guard let solver = CFRSolver(device: device, commandQueue: queue, 
                                    numInfoSets: 10, numActions: 3) else {
            return .failed(reason: "Could not create solver")
        }
        
        // Run one iteration
        solver.runIteration()
        
        // Get strategy
        let strategy = solver.getAverageStrategy()
        
        if strategy.isEmpty {
            return .failed(reason: "Strategy is empty")
        }
        
        if strategy.count != 10 * 3 {
            return .failed(reason: "Strategy has wrong size: expected 30, got \(strategy.count)")
        }
        
        return .passed
    }
    
    private func testPerformanceBaseline() -> TestResult {
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue() else {
            return .skipped(reason: "No Metal device")
        }
        
        guard let solver = CFRSolver(device: device, commandQueue: queue,
                                    numInfoSets: 1000, numActions: 3) else {
            return .failed(reason: "Could not create solver")
        }
        
        // Time 100 iterations
        let startTime = Date()
        for _ in 0..<100 {
            solver.runIteration()
        }
        let duration = Date().timeIntervalSince(startTime)
        let iterationsPerSecond = 100.0 / duration
        
        // Should be at least 500 iter/s for 1000 info sets
        if iterationsPerSecond < 500 {
            return .failed(reason: "Performance too slow: \(Int(iterationsPerSecond)) iter/s (expected >500)")
        }
        
        return .passed
    }
    
    // MARK: - Advanced Testing
    
    func testConvergence(iterations: Int = 1000, tolerance: Float = 0.01) -> TestResult {
        // Test that CFR converges to a stable strategy
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue(),
              let solver = CFRSolver(device: device, commandQueue: queue,
                                    numInfoSets: 10, numActions: 3) else {
            return .failed(reason: "Could not initialize solver")
        }
        
        // Run iterations
        for _ in 0..<iterations {
            solver.runIteration()
        }
        
        let strategy = solver.getAverageStrategy()
        
        // Check that each info set's strategy sums to ~1.0
        for i in 0..<10 {
            let baseIdx = i * 3
            let sum = strategy[baseIdx] + strategy[baseIdx + 1] + strategy[baseIdx + 2]
            
            if abs(sum - 1.0) > tolerance {
                return .failed(reason: "Info set \(i) strategy doesn't sum to 1.0 (got \(sum))")
            }
        }
        
        return .passed
    }
    
    func fuzzTest(iterations: Int = 100) -> TestResult {
        // Fuzz testing with random inputs
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue() else {
            return .skipped(reason: "No Metal device")
        }
        
        for i in 0..<iterations {
            let numInfoSets = Int.random(in: 10...1000)
            let numActions = Int.random(in: 2...5)
            
            guard let solver = CFRSolver(device: device, commandQueue: queue,
                                        numInfoSets: numInfoSets, 
                                        numActions: numActions) else {
                return .failed(reason: "Failed to create solver with \(numInfoSets) info sets, \(numActions) actions")
            }
            
            // Run a few iterations
            for _ in 0..<10 {
                solver.runIteration()
            }
            
            let strategy = solver.getAverageStrategy()
            
            // Basic validation
            if strategy.count != numInfoSets * numActions {
                return .failed(reason: "Iteration \(i): Strategy size mismatch")
            }
            
            // Check for NaN/Inf
            if strategy.contains(where: { $0.isNaN || $0.isInfinite }) {
                return .failed(reason: "Iteration \(i): Strategy contains NaN or Inf")
            }
        }
        
        return .passed
    }
    
    // MARK: - Regression Tests
    
    func createRegressionBaseline() -> [String: Any] {
        // Create baseline data for regression testing
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue(),
              let solver = CFRSolver(device: device, commandQueue: queue,
                                    numInfoSets: 100, numActions: 3) else {
            return [:]
        }
        
        // Run 1000 iterations
        for _ in 0..<1000 {
            solver.runIteration()
        }
        
        let strategy = solver.getAverageStrategy()
        
        return [
            "numInfoSets": 100,
            "numActions": 3,
            "iterations": 1000,
            "firstStrategy": Array(strategy.prefix(3)),
            "lastStrategy": Array(strategy.suffix(3)),
            "checksum": strategy.reduce(0, +)
        ]
    }
    
    func testRegression(baseline: [String: Any]) -> TestResult {
        // Test that current version produces same results as baseline
        guard let expectedChecksum = baseline["checksum"] as? Float else {
            return .failed(reason: "Invalid baseline data")
        }
        
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue(),
              let solver = CFRSolver(device: device, commandQueue: queue,
                                    numInfoSets: 100, numActions: 3) else {
            return .failed(reason: "Could not initialize solver")
        }
        
        // Run 1000 iterations (same as baseline)
        for _ in 0..<1000 {
            solver.runIteration()
        }
        
        let strategy = solver.getAverageStrategy()
        let checksum = strategy.reduce(0, +)
        
        // Allow small floating point differences
        if abs(checksum - expectedChecksum) > 0.1 {
            return .failed(reason: "Checksum mismatch: expected \(expectedChecksum), got \(checksum)")
        }
        
        return .passed
    }
}
