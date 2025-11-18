# Agent System Documentation

The Poker Solver includes three intelligent agents that work together to provide debugging, testing, and visualization capabilities.

## 🤖 The Three Agents

### 1. 🔍 Debug Agent
**Purpose:** Monitor, diagnose, and report issues in real-time

**Capabilities:**
- Performance profiling with microsecond precision
- Memory usage monitoring
- Metal device diagnostics
- Data validation (strategies, regrets)
- Comprehensive logging system
- Diagnostic report generation

**Usage:**
```bash
# Run with Debug Agent
make debug-mode

# Or with benchmarks
make benchmark
```

**Features:**
- ✅ Real-time performance tracking
- ✅ Metal resource diagnostics
- ✅ Memory leak detection
- ✅ Data integrity validation
- ✅ Configurable log levels
- ✅ Exportable diagnostic reports

---

### 2. 🧪 Test Agent
**Purpose:** Autonomous testing and validation

**Capabilities:**
- Unit test execution
- Algorithm correctness validation
- Performance baseline testing
- Fuzz testing
- Regression testing
- Convergence testing

**Usage:**
```bash
# Run all tests
make test

# Quick tests
make quick-test
```

**Built-in Tests:**
- ✅ Metal device availability
- ✅ Shader compilation
- ✅ Regret matching correctness
- ✅ Strategy normalization
- ✅ Buffer allocation
- ✅ Parallel execution
- ✅ Performance baseline

---

### 3. 🎨 UI Agent
**Purpose:** Interactive visualization and control

**Capabilities:**
- Real-time performance monitoring
- Strategy visualization
- Configuration interface
- Interactive controls
- Chart visualizations
- System diagnostics

**Usage:**
```bash
# Launch UI
make ui
```

**Features:**
- 📊 Dashboard with live metrics
- ⚙️ Configuration panel
- 📈 Interactive charts
- 🔍 Diagnostic viewer
- 🎮 Start/stop controls

---

## 📖 Detailed Documentation

### Debug Agent

#### Initialization

```swift
let debugAgent = DebugAgent(logLevel: .info)
debugAgent.enablePerformanceMonitoring = true
debugAgent.enableMemoryMonitoring = true
debugAgent.enableDataValidation = true
```

#### Log Levels

```swift
enum DiagnosticLevel {
    case verbose  // Everything (development)
    case info     // Important events (default)
    case warning  // Potential issues
    case error    // Actual problems
    case critical // System failures
}
```

#### Categories

```swift
enum DiagnosticCategory {
    case metal        // Metal API issues
    case memory       // Memory problems
    case performance  // Performance metrics
    case algorithm    // Algorithm issues
    case data         // Data validation
}
```

#### Logging

```swift
// Basic logging
debugAgent.log(.info, category: .metal, 
              message: "Device initialized")

// With context
debugAgent.log(.warning, category: .memory, 
              message: "High memory usage", 
              context: ["memory": "1.2GB"])
```

#### Performance Monitoring

```swift
// Start timer
let timer = debugAgent.startTiming("my_operation")

// Do work
performWork()

// Stop timer (automatically records)
timer.stop()

// Get statistics
if let stats = debugAgent.getPerformanceStats(operation: "my_operation") {
    print("Average: \(stats.avg)s")
    print("Min: \(stats.min)s")
    print("Max: \(stats.max)s")
}
```

#### Metal Diagnostics

```swift
// Diagnose device
debugAgent.diagnoseMetalDevice(device)

// Validate buffer
debugAgent.diagnoseBuffer(buffer, expectedSize: size, name: "regrets")

// Check pipeline
debugAgent.diagnosePipeline(pipeline, name: "compute_strategy")
```

#### Memory Monitoring

```swift
// Check current memory usage
debugAgent.checkMemoryUsage()
// Logs: "Memory usage: 245.67 MB"
```

#### Data Validation

```swift
// Validate regrets
let isValid = debugAgent.validateRegrets(regrets, 
                                         numInfoSets: 1000, 
                                         numActions: 3)

// Validate strategy
let isValid = debugAgent.validateStrategy(strategy,
                                         numInfoSets: 1000,
                                         numActions: 3)
```

#### Reports

```swift
// Generate report
let report = debugAgent.generateDiagnosticReport()
print(report)

// Save to file
try debugAgent.saveReport(to: "diagnostic_report.txt")
```

---

### Test Agent

#### Initialization

```swift
let testAgent = TestAgent()
testAgent.verboseOutput = true
testAgent.stopOnFirstFailure = false
```

#### Running Tests

```swift
// Run all tests
let report = testAgent.runAllTests()
testAgent.printReport(report)

// Run specific category
let report = testAgent.runTests(category: .algorithm)

// Check results
if report.failed == 0 {
    print("All tests passed!")
}
```

#### Test Categories

```swift
enum TestCategory {
    case metal        // Metal API tests
    case algorithm    // CFR algorithm tests
    case performance  // Performance tests
    case integration  // Integration tests
    case regression   // Regression tests
}
```

#### Custom Tests

```swift
// Register a custom test
testAgent.registerTest(name: "My Custom Test", 
                       category: .algorithm) {
    // Test logic
    if someCondition {
        return .passed
    } else {
        return .failed(reason: "Condition not met")
    }
}
```

#### Built-in Tests

**Metal Tests:**
- Metal Device Available
- Metal Shader Compilation

**Algorithm Tests:**
- Regret Matching Correctness
- Strategy Normalization

**Integration Tests:**
- Buffer Allocation
- Parallel Execution

**Performance Tests:**
- Performance Baseline (>500 iter/s)

#### Advanced Tests

```swift
// Convergence test
let result = testAgent.testConvergence(iterations: 1000, 
                                       tolerance: 0.01)

// Fuzz test
let result = testAgent.fuzzTest(iterations: 100)

// Regression test
let baseline = testAgent.createRegressionBaseline()
let result = testAgent.testRegression(baseline: baseline)
```

#### Test Results

```swift
enum TestResult {
    case passed
    case failed(reason: String)
    case skipped(reason: String)
}
```

---

### UI Agent

#### Overview

The UI Agent provides a full SwiftUI interface with multiple tabs:

**Tabs:**
1. **Dashboard** - Real-time metrics and charts
2. **Configuration** - Solver settings
3. **Visualization** - Strategy heatmaps and distributions
4. **Diagnostics** - System info and logs

#### Dashboard Tab

**Features:**
- Performance chart (iterations/second over time)
- Strategy convergence visualization
- Top 10 info set strategies
- Real-time updates

#### Configuration Tab

**Settings:**
- Problem size (info sets, actions)
- CFR variant selection (Vanilla, CFR+, MC-CFR)
- Learning rate
- Update frequency
- Profiling toggle

#### Visualization Tab

**Charts:**
- Strategy heatmap (color-coded)
- Action distribution bar chart
- Regret evolution line chart

#### Diagnostics Tab

**Information:**
- System information (device, memory, GPU)
- Performance metrics (avg/min/max iteration time)
- Debug log viewer
- Export diagnostics button

#### Controls

**Sidebar:**
- Status indicator (running/stopped)
- Current statistics
- Start/Stop button
- Reset button

---

## 🚀 Quick Start Examples

### Example 1: Run Tests

```bash
make test
```

Output:
```
🧪 Running Test Suite
======================================================================

Running: Metal Device Available... ✅ PASSED
Running: Metal Shader Compilation... ✅ PASSED
Running: Regret Matching Correctness... ✅ PASSED
Running: Strategy Normalization... ✅ PASSED
Running: Buffer Allocation... ✅ PASSED
Running: Parallel Execution... ✅ PASSED
Running: Performance Baseline... ✅ PASSED

======================================================================
📊 Test Results
======================================================================
Total Tests: 7
Passed:      7 ✅
Failed:      0 ❌
Skipped:     0 ⏭️
Duration:    2.145s
======================================================================

Success Rate: 100.0%

🎉 All tests passed!
```

### Example 2: Run Benchmark with Debug Agent

```bash
make benchmark
```

Output:
```
📊 Benchmark Mode with Debug Agent

ℹ️ [METAL] Metal initialized successfully on: Apple M3 Pro
  └─ name: Apple M3 Pro
  └─ maxThreadsPerThreadgroup: 1024

======================================================================
Testing: Small (100 info sets)
======================================================================
ℹ️ [ALGORITHM] Creating solver
ℹ️ [METAL] Buffer validated

Results:
  Duration: 0.150s
  Speed: 6667 iter/s
  Avg per iteration: 0.15ms

...

Performance Summary
======================================================================

CFR_Iterations_Small:
  Average: 0.15ms
  Min:     0.15ms
  Max:     0.16ms
  Count:   1

...

📄 Diagnostic report saved to: diagnostic_report.txt
```

### Example 3: Debug Mode

```bash
make debug-mode
```

Output:
```
🔍 Debug Mode

ℹ️ [METAL] Diagnosing Metal device
💬 [METAL] Pipeline validated
  └─ name: compute_strategy
  └─ maxThreads: 1024

🔄 Running 100 iterations with full monitoring...

💬 [MEMORY] Memory usage
  └─ residentSize: 145.23 MB

💬 [DATA] Strategy validated
  └─ numInfoSets: 100

╔══════════════════════════════════════════════════════════════╗
║                    DIAGNOSTIC REPORT                         ║
╚══════════════════════════════════════════════════════════════╝

Events:
  Total: 215
  Errors: 0
  Warnings: 0

Performance Metrics:
  iteration_0: avg 0.15ms
  iteration_20: avg 0.14ms
  ...

🧪 Running Unit Tests...

📊 Test Results
======================================================================
Total Tests: 7
Passed:      7 ✅
...
```

### Example 4: Launch UI

```bash
make ui
```

This launches a full graphical interface with:
- Real-time dashboard
- Interactive configuration
- Visual charts
- System diagnostics

---

## 🔧 Integration Examples

### Using Agents Together

```swift
// Initialize agents
let debugAgent = DebugAgent(logLevel: .info)
let testAgent = TestAgent()

// Run tests with debugging
testAgent.verboseOutput = true
debugAgent.log(.info, category: .algorithm, 
              message: "Starting test suite")

let report = testAgent.runAllTests()

if report.failed > 0 {
    debugAgent.log(.error, category: .algorithm,
                  message: "Tests failed",
                  context: ["failedCount": report.failed])
}

// Save diagnostic report
try debugAgent.saveReport(to: "test_diagnostics.txt")
```

### Custom Test with Debug Agent

```swift
testAgent.registerTest(name: "Performance Test with Debugging",
                       category: .performance) {
    let timer = debugAgent.startTiming("custom_performance_test")
    
    // Run test
    let solver = CFRSolver(...)
    for _ in 0..<1000 {
        solver.runIteration()
    }
    
    timer.stop()
    
    if let stats = debugAgent.getPerformanceStats(operation: "custom_performance_test") {
        let iterPerSec = 1000.0 / stats.avg
        if iterPerSec < 500 {
            return .failed(reason: "Too slow: \(Int(iterPerSec)) iter/s")
        }
    }
    
    return .passed
}
```

---

## 📊 Agent Communication

The agents can work together:

```
TestAgent ──> runs tests
    │
    ├──> uses DebugAgent for logging
    │
    └──> generates report

DebugAgent ──> monitors everything
    │
    ├──> tracks performance
    │
    └──> validates data

UIAgent ──> visualizes
    │
    ├──> displays DebugAgent metrics
    │
    └──> shows TestAgent results
```

---

## 🎯 Best Practices

### For Debug Agent:
1. Use appropriate log levels (verbose for dev, info for prod)
2. Always validate buffers after allocation
3. Check memory periodically in long-running tasks
4. Save diagnostic reports for post-mortem analysis

### For Test Agent:
1. Run tests before every commit
2. Create regression baselines regularly
3. Use fuzz testing for edge cases
4. Set up CI/CD with automated testing

### For UI Agent:
1. Monitor performance in real-time during development
2. Use heatmaps to identify strategy patterns
3. Export diagnostics when issues occur
4. Adjust configuration interactively for experimentation

---

## 🐛 Troubleshooting

### Debug Agent Issues

**Problem:** Too much logging
```swift
debugAgent.logLevel = .warning  // Reduce verbosity
```

**Problem:** Performance overhead
```swift
debugAgent.enablePerformanceMonitoring = false  // Disable in prod
```

### Test Agent Issues

**Problem:** Tests running slowly
```swift
testAgent.verboseOutput = false  // Reduce output
```

**Problem:** Tests failing on first failure
```swift
testAgent.stopOnFirstFailure = false  // Run all tests
```

### UI Agent Issues

**Problem:** UI requires macOS 13.0+
```bash
# Check your macOS version
sw_vers

# Upgrade if needed or use command-line agents
```

---

## 📚 API Reference

### Debug Agent API

```swift
// Initialization
init(logLevel: DiagnosticLevel = .info)

// Logging
func log(_ level: DiagnosticLevel, 
         category: DiagnosticCategory,
         message: String, 
         context: [String: Any] = [:])

// Performance
func startTiming(_ operation: String) -> PerformanceTimer
func recordTiming(operation: String, duration: TimeInterval)
func getPerformanceStats(operation: String) -> (avg, min, max, count)?

// Diagnostics
func diagnoseMetalDevice(_ device: MTLDevice)
func diagnoseBuffer(_ buffer: MTLBuffer, expectedSize: Int, name: String)
func diagnosePipeline(_ pipeline: MTLComputePipelineState?, name: String)

// Memory
func checkMemoryUsage()

// Validation
func validateRegrets(_ regrets: [Float], numInfoSets: Int, numActions: Int) -> Bool
func validateStrategy(_ strategy: [Float], numInfoSets: Int, numActions: Int) -> Bool

// Reports
func generateDiagnosticReport() -> String
func saveReport(to path: String) throws
```

### Test Agent API

```swift
// Initialization
init()

// Configuration
var verboseOutput: Bool
var stopOnFirstFailure: Bool

// Registration
func registerTest(name: String, category: TestCategory, 
                 test: @escaping () -> TestResult)

// Execution
func runAllTests() -> TestReport
func runTests(category: TestCategory) -> TestReport

// Advanced
func testConvergence(iterations: Int, tolerance: Float) -> TestResult
func fuzzTest(iterations: Int) -> TestResult
func createRegressionBaseline() -> [String: Any]
func testRegression(baseline: [String: Any]) -> TestResult

// Reporting
func printReport(_ report: TestReport)
```

---

## 🚀 Advanced Usage

### Creating Custom Agents

You can create your own agents following the same pattern:

```swift
class MyCustomAgent {
    // Agent state
    private var state: AgentState
    
    // Configuration
    var option1: Bool = true
    var option2: Int = 100
    
    init() {
        // Initialize agent
    }
    
    func performTask() {
        // Agent logic
    }
    
    func generateReport() -> String {
        // Report generation
    }
}
```

### Agent Coordination

```swift
class AgentCoordinator {
    let debugAgent: DebugAgent
    let testAgent: TestAgent
    
    init() {
        debugAgent = DebugAgent()
        testAgent = TestAgent()
    }
    
    func runFullDiagnostics() {
        // Run tests
        let report = testAgent.runAllTests()
        
        // Log results
        debugAgent.log(.info, category: .algorithm,
                      message: "Tests complete",
                      context: ["passed": report.passed,
                               "failed": report.failed])
        
        // Generate combined report
        print(debugAgent.generateDiagnosticReport())
        testAgent.printReport(report)
    }
}
```

---

Happy debugging, testing, and visualizing! 🚀
