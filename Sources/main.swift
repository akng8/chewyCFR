import Metal
import Foundation
import SwiftUI

// MARK: - Agent Orchestrator
// Coordinates all agents: Debug, Test, and UI

@main
struct PokerSolverApp {
    static func main() {
        // Parse command line arguments
        let args = CommandLine.arguments

        if args.contains("--test") {
            runTests()
        } else if args.contains("--benchmark") {
            runBenchmark()
        } else if args.contains("--ui") {
            if #available(macOS 13.0, *) {
                runUI()
            } else {
                print("UI requires macOS 13.0 or later")
                exit(1)
            }
        } else if args.contains("--debug") {
            runDebugMode()
        } else if args.contains("--test-scenarios") {
            if #available(macOS 13.0, *) {
                runTestScenarios(args: args)
            } else {
                print("Test scenarios require macOS 13.0 or later")
                exit(1)
            }
        } else {
            printHelp()
        }
    }

    // MARK: - Test Mode

    static func runTests() {
        print("🧪 Test Agent Mode\n")

        let testAgent = TestAgent()
        testAgent.verboseOutput = true

        // Run all tests
        let report = testAgent.runAllTests()
        testAgent.printReport(report)

        // Run additional tests
        print("\n🔬 Running Advanced Tests...\n")

        print("Testing convergence... ", terminator: "")
        let convergenceResult = testAgent.testConvergence(iterations: 500)
        printTestResult(convergenceResult)

        print("Running fuzz tests... ", terminator: "")
        let fuzzResult = testAgent.fuzzTest(iterations: 50)
        printTestResult(fuzzResult)

        // Exit with appropriate code
        exit(report.failed == 0 ? 0 : 1)
    }

    static func printTestResult(_ result: TestAgent.TestResult) {
        switch result {
        case .passed:
            print("✅ PASSED")
        case .failed(let reason):
            print("❌ FAILED: \(reason)")
        case .skipped(let reason):
            print("⏭️  SKIPPED: \(reason)")
        }
    }

    // MARK: - Benchmark Mode

    static func runBenchmark() {
        print("📊 Benchmark Mode with Debug Agent\n")

        // Initialize debug agent
        let debugAgent = DebugAgent(logLevel: .info)
        debugAgent.enablePerformanceMonitoring = true
        debugAgent.enableMemoryMonitoring = true

        guard let device = MTLCreateSystemDefaultDevice() else {
            print("❌ Metal is not supported on this device")
            exit(1)
        }

        debugAgent.diagnoseMetalDevice(device)

        guard let commandQueue = device.makeCommandQueue() else {
            debugAgent.log(.critical, category: .metal, message: "Failed to create command queue")
            exit(1)
        }

        // Test configurations
        let testConfigs: [(name: String, infoSets: Int, iterations: Int)] = [
            ("Small", 100, 1000),
            ("Medium", 1000, 1000),
            ("Large", 10000, 500),
            ("XLarge", 50000, 100)
        ]

        for config in testConfigs {
            print("\n" + String(repeating: "=", count: 70))
            print("Testing: \(config.name) (\(config.infoSets) info sets)")
            print(String(repeating: "=", count: 70))

            debugAgent.log(.info, category: .algorithm,
                          message: "Creating solver",
                          context: ["infoSets": config.infoSets])

            guard let solver = CFRSolver(device: device,
                                        commandQueue: commandQueue,
                                        numInfoSets: config.infoSets,
                                        numActions: 3) else {
                debugAgent.log(.error, category: .metal, message: "Failed to create solver")
                continue
            }

            // Validate buffers
            if let buffer = solver.regretsBuffer {
                let expectedSize = config.infoSets * 3 * MemoryLayout<Float>.stride
                debugAgent.diagnoseBuffer(buffer, expectedSize: expectedSize, name: "regrets")
            }

            // Benchmark iterations
            let timer = debugAgent.startTiming("CFR_Iterations_\(config.name)")

            for i in 0..<config.iterations {
                solver.runIteration()

                // Periodic memory check
                if i % 100 == 0 {
                    debugAgent.checkMemoryUsage()
                }
            }

            timer.stop()

            // Validate results
            let strategy = solver.getAverageStrategy()
            debugAgent.log(.info, category: .algorithm,
                          message: "Iterations complete",
                          context: ["strategySize": strategy.count])

            // Print stats
            if let stats = debugAgent.getPerformanceStats(operation: "CFR_Iterations_\(config.name)") {
                print("\nResults:")
                print("  Duration: \(String(format: "%.3fs", stats.avg))")
                print("  Speed: \(String(format: "%.0f iter/s", Double(config.iterations) / stats.avg))")
                print("  Avg per iteration: \(String(format: "%.3fms", stats.avg * 1000 / Double(config.iterations)))")
            }
        }

        // Print final summary
        print("\n")
        debugAgent.printPerformanceSummary()

        // Generate and save diagnostic report
        do {
            try debugAgent.saveReport(to: "diagnostic_report.txt")
            print("📄 Diagnostic report saved to: diagnostic_report.txt\n")
        } catch {
            print("⚠️  Failed to save diagnostic report: \(error)")
        }
    }

    // MARK: - Debug Mode

    static func runDebugMode() {
        print("🔍 Debug Mode\n")

        let debugAgent = DebugAgent(logLevel: .verbose)
        let testAgent = TestAgent()

        // Initialize Metal with full diagnostics
        guard let device = MTLCreateSystemDefaultDevice() else {
            print("❌ No Metal device found")
            exit(1)
        }

        debugAgent.diagnoseMetalDevice(device)

        guard let commandQueue = device.makeCommandQueue() else {
            debugAgent.log(.critical, category: .metal, message: "Failed to create command queue")
            exit(1)
        }

        // Create solver with monitoring
        print("\n📦 Creating solver...")
        guard let solver = CFRSolver(device: device,
                                    commandQueue: commandQueue,
                                    numInfoSets: 100,
                                    numActions: 3) else {
            debugAgent.log(.critical, category: .metal, message: "Failed to create solver")
            exit(1)
        }

        // Diagnose all pipelines
        debugAgent.diagnosePipeline(solver.computeStrategyPipeline, name: "compute_strategy")
        debugAgent.diagnosePipeline(solver.updateRegretsPipeline, name: "update_regrets")
        debugAgent.diagnosePipeline(solver.accumulateStrategyPipeline, name: "accumulate_strategy")
        debugAgent.diagnosePipeline(solver.computeAveragePipeline, name: "compute_average_strategy")

        // Run a few iterations with detailed monitoring
        print("\n🔄 Running 100 iterations with full monitoring...\n")

        for i in 0..<100 {
            let iterTimer = debugAgent.startTiming("iteration_\(i)")
            solver.runIteration()
            iterTimer.stop()

            if i % 20 == 0 {
                debugAgent.checkMemoryUsage()

                let strategy = solver.getAverageStrategy()
                let isValid = debugAgent.validateStrategy(strategy,
                                                          numInfoSets: 100,
                                                          numActions: 3)

                if !isValid {
                    debugAgent.log(.error, category: .data,
                                  message: "Strategy validation failed at iteration \(i)")
                }
            }
        }

        print("\n" + debugAgent.generateDiagnosticReport())

        // Run unit tests in debug mode
        print("\n🧪 Running Unit Tests...\n")
        testAgent.verboseOutput = false
        let report = testAgent.runAllTests()
        testAgent.printReport(report)
    }

    // MARK: - Test Scenarios Mode

    @available(macOS 13.0, *)
    static func runTestScenarios(args: [String]) {
        // Parse arguments
        if args.contains("--list") {
            ScenarioRunner.listScenarios()
            return
        }

        if args.contains("--quick") {
            ScenarioRunner.runQuickTest()
            return
        }

        // Check if specific scenario number provided
        let scenarioNumber = args.dropFirst().compactMap { Int($0) }.first

        // Determine iteration count
        var iterations = 1000
        if let iterIndex = args.firstIndex(of: "--iterations"),
           iterIndex + 1 < args.count,
           let customIterations = Int(args[iterIndex + 1]) {
            iterations = customIterations
        }

        // Determine verbosity
        let verbose = !args.contains("--quiet")

        if let number = scenarioNumber {
            ScenarioRunner.runSingleScenario(number, iterations: iterations, verbose: verbose)
        } else {
            ScenarioRunner.runAllScenarios(iterations: iterations, verbose: verbose)
        }
    }

    // MARK: - UI Mode

    @available(macOS 13.0, *)
    static func runUI() {
        print("🎨 Launching Poker Solver UI...\n")

        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }

    // MARK: - Help

    static func printHelp() {
        print("""
        Poker Solver - Metal Edition with Multi-Variant Support
        ========================================================

        Usage: poker-solver [mode]

        Modes:
          --test              Run unit tests with Test Agent
          --test-scenarios    Run 2-7 Single Draw CFR debugging scenarios
          --benchmark         Run performance benchmarks with Debug Agent
          --debug             Run in debug mode with full diagnostics
          --ui                Launch interactive UI (macOS 13.0+)
          --help              Show this help message

        Examples:
          poker-solver --test                          # Run all tests
          poker-solver --test-scenarios                # Run all 6 debugging scenarios
          poker-solver --test-scenarios --list         # List available scenarios
          poker-solver --test-scenarios 1              # Run scenario #1 only
          poker-solver --test-scenarios --quick        # Quick sanity check
          poker-solver --test-scenarios --iterations 5000  # Custom iterations
          poker-solver --benchmark                     # Benchmark different sizes
          poker-solver --debug                         # Debug mode with monitoring
          poker-solver --ui                            # Launch visual interface

        Supported Game Variants:
          🂡 No-Limit Hold'em       - Classic Texas Hold'em
          🃏 Pot-Limit Omaha        - 4-card PLO
          🃏 5-Card Omaha           - 5-card PLO variant
          📊 Short Deck             - 6+ Hold'em (36-card deck)
          🔄 2-7 Single Draw        - Deuce to Seven lowball
          🔄 2-7 Triple Draw        - Triple draw lowball

        Agents:
          🔍 Debug Agent    - Monitors performance, memory, and data
          🧪 Test Agent     - Runs unit tests and validations
          🎨 UI Agent       - Interactive visualization and control

        For more information, see the documentation.
        """)
    }
}

// MARK: - App Delegate for UI Mode

@available(macOS 13.0, *)
class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let viewModel = PokerSolverViewModel()
        let contentView = PokerSolverView(viewModel: viewModel)

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1200, height: 800),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )

        window?.title = "Poker Solver - Metal Edition"
        window?.contentView = NSHostingView(rootView: contentView)
        window?.center()
        window?.makeKeyAndOrderFront(nil)

        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}
