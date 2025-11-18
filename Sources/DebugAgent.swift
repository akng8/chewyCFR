import Metal
import Foundation

// MARK: - Debugging Agent
// An intelligent agent that monitors, diagnoses, and reports issues in the poker solver

class DebugAgent {
    
    enum DiagnosticLevel {
        case verbose  // Everything
        case info     // Important events
        case warning  // Potential issues
        case error    // Actual problems
        case critical // System failures
    }
    
    enum DiagnosticCategory {
        case metal
        case memory
        case performance
        case algorithm
        case data
    }
    
    struct DiagnosticEvent {
        let timestamp: Date
        let level: DiagnosticLevel
        let category: DiagnosticCategory
        let message: String
        let context: [String: Any]
    }
    
    // Configuration
    var logLevel: DiagnosticLevel = .info
    var enablePerformanceMonitoring = true
    var enableMemoryMonitoring = true
    var enableDataValidation = true
    
    // State
    private var events: [DiagnosticEvent] = []
    private var performanceMetrics: [String: [TimeInterval]] = [:]
    private let maxEventsStored = 1000
    
    // MARK: - Initialization
    
    init(logLevel: DiagnosticLevel = .info) {
        self.logLevel = logLevel
        log(.info, category: .metal, message: "Debug Agent initialized")
    }
    
    // MARK: - Logging
    
    func log(_ level: DiagnosticLevel, category: DiagnosticCategory, 
             message: String, context: [String: Any] = [:]) {
        let event = DiagnosticEvent(
            timestamp: Date(),
            level: level,
            category: category,
            message: message,
            context: context
        )
        
        events.append(event)
        if events.count > maxEventsStored {
            events.removeFirst()
        }
        
        // Print if level is high enough
        if shouldPrint(level: level) {
            printEvent(event)
        }
    }
    
    private func shouldPrint(level: DiagnosticLevel) -> Bool {
        let levels: [DiagnosticLevel] = [.verbose, .info, .warning, .error, .critical]
        guard let currentIndex = levels.firstIndex(of: logLevel),
              let eventIndex = levels.firstIndex(of: level) else {
            return false
        }
        return eventIndex >= currentIndex
    }
    
    private func printEvent(_ event: DiagnosticEvent) {
        let icon = iconFor(level: event.level)
        let categoryStr = "\(event.category)".uppercased()
        let timestamp = timeFormatter.string(from: event.timestamp)
        
        print("[\(timestamp)] \(icon) [\(categoryStr)] \(event.message)")
        
        if !event.context.isEmpty {
            for (key, value) in event.context {
                print("  └─ \(key): \(value)")
            }
        }
    }
    
    private func iconFor(level: DiagnosticLevel) -> String {
        switch level {
        case .verbose: return "💬"
        case .info: return "ℹ️"
        case .warning: return "⚠️"
        case .error: return "❌"
        case .critical: return "🔥"
        }
    }
    
    private lazy var timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()
    
    // MARK: - Metal Diagnostics
    
    func diagnoseMetalDevice(_ device: MTLDevice) {
        log(.info, category: .metal, message: "Diagnosing Metal device", context: [
            "name": device.name,
            "lowPower": device.isLowPower,
            "removable": device.isRemovable,
            "maxThreadsPerThreadgroup": device.maxThreadsPerThreadgroup.width,
            "maxBufferLength": device.maxBufferLength,
            "supportsFamily": device.supportsFamily(.apple7) ? "Apple7+" : "Older"
        ])
        
        // Check for potential issues
        if device.isLowPower {
            log(.warning, category: .metal, message: "Device is in low power mode - performance may be reduced")
        }
        
        if device.maxThreadsPerThreadgroup.width < 256 {
            log(.warning, category: .metal, message: "Low thread count support", context: [
                "maxThreads": device.maxThreadsPerThreadgroup.width
            ])
        }
    }
    
    func diagnoseBuffer(_ buffer: MTLBuffer, expectedSize: Int, name: String) {
        let actualSize = buffer.length
        
        if actualSize != expectedSize {
            log(.error, category: .memory, message: "Buffer size mismatch", context: [
                "bufferName": name,
                "expectedSize": expectedSize,
                "actualSize": actualSize,
                "difference": actualSize - expectedSize
            ])
        } else {
            log(.verbose, category: .memory, message: "Buffer validated", context: [
                "bufferName": name,
                "size": actualSize
            ])
        }
    }
    
    func diagnosePipeline(_ pipeline: MTLComputePipelineState?, name: String) {
        if let pipeline = pipeline {
            log(.verbose, category: .metal, message: "Pipeline validated", context: [
                "name": name,
                "maxThreads": pipeline.maxTotalThreadsPerThreadgroup,
                "threadExecutionWidth": pipeline.threadExecutionWidth
            ])
        } else {
            log(.critical, category: .metal, message: "Pipeline is nil", context: [
                "name": name
            ])
        }
    }
    
    // MARK: - Performance Monitoring
    
    func startTiming(_ operation: String) -> PerformanceTimer {
        return PerformanceTimer(agent: self, operation: operation)
    }
    
    func recordTiming(operation: String, duration: TimeInterval) {
        if performanceMetrics[operation] == nil {
            performanceMetrics[operation] = []
        }
        performanceMetrics[operation]?.append(duration)
        
        log(.verbose, category: .performance, message: "Operation completed", context: [
            "operation": operation,
            "duration": String(format: "%.3fms", duration * 1000)
        ])
    }
    
    func getPerformanceStats(operation: String) -> (avg: TimeInterval, min: TimeInterval, max: TimeInterval, count: Int)? {
        guard let timings = performanceMetrics[operation], !timings.isEmpty else {
            return nil
        }
        
        let avg = timings.reduce(0, +) / Double(timings.count)
        let min = timings.min() ?? 0
        let max = timings.max() ?? 0
        
        return (avg, min, max, timings.count)
    }
    
    func printPerformanceSummary() {
        print("\n" + String(repeating: "=", count: 60))
        print("Performance Summary")
        print(String(repeating: "=", count: 60))
        
        for (operation, _) in performanceMetrics.sorted(by: { $0.key < $1.key }) {
            if let stats = getPerformanceStats(operation: operation) {
                print("\n\(operation):")
                print("  Average: \(String(format: "%.3fms", stats.avg * 1000))")
                print("  Min:     \(String(format: "%.3fms", stats.min * 1000))")
                print("  Max:     \(String(format: "%.3fms", stats.max * 1000))")
                print("  Count:   \(stats.count)")
            }
        }
        print(String(repeating: "=", count: 60) + "\n")
    }
    
    // MARK: - Memory Monitoring
    
    func checkMemoryUsage() {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size) / 4
        
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }
        
        if result == KERN_SUCCESS {
            let usedMemoryMB = Double(info.resident_size) / 1024.0 / 1024.0
            
            log(.verbose, category: .memory, message: "Memory usage", context: [
                "residentSize": String(format: "%.2f MB", usedMemoryMB)
            ])
            
            // Warn if memory usage is high
            if usedMemoryMB > 1000 {
                log(.warning, category: .memory, message: "High memory usage detected", context: [
                    "residentSize": String(format: "%.2f MB", usedMemoryMB)
                ])
            }
        }
    }
    
    // MARK: - Data Validation
    
    func validateRegrets(_ regrets: [Float], numInfoSets: Int, numActions: Int) -> Bool {
        let expectedCount = numInfoSets * numActions
        
        if regrets.count != expectedCount {
            log(.error, category: .data, message: "Regrets array size mismatch", context: [
                "expected": expectedCount,
                "actual": regrets.count
            ])
            return false
        }
        
        // Check for NaN or Inf
        let hasInvalid = regrets.contains { $0.isNaN || $0.isInfinite }
        if hasInvalid {
            log(.error, category: .data, message: "Regrets contain NaN or Inf values")
            return false
        }
        
        log(.verbose, category: .data, message: "Regrets validated", context: [
            "count": regrets.count,
            "min": regrets.min() ?? 0,
            "max": regrets.max() ?? 0
        ])
        
        return true
    }
    
    func validateStrategy(_ strategy: [Float], numInfoSets: Int, numActions: Int) -> Bool {
        let expectedCount = numInfoSets * numActions
        
        if strategy.count != expectedCount {
            log(.error, category: .data, message: "Strategy array size mismatch", context: [
                "expected": expectedCount,
                "actual": strategy.count
            ])
            return false
        }
        
        // Check each info set sums to ~1.0
        for i in 0..<numInfoSets {
            let baseIdx = i * numActions
            var sum: Float = 0.0
            
            for a in 0..<numActions {
                let prob = strategy[baseIdx + a]
                
                // Check for invalid values
                if prob < 0 || prob > 1 || prob.isNaN || prob.isInfinite {
                    log(.error, category: .data, message: "Invalid strategy probability", context: [
                        "infoSet": i,
                        "action": a,
                        "probability": prob
                    ])
                    return false
                }
                
                sum += prob
            }
            
            // Allow small floating point error
            if abs(sum - 1.0) > 0.01 {
                log(.warning, category: .data, message: "Strategy doesn't sum to 1.0", context: [
                    "infoSet": i,
                    "sum": sum
                ])
            }
        }
        
        log(.verbose, category: .data, message: "Strategy validated", context: [
            "numInfoSets": numInfoSets
        ])
        
        return true
    }
    
    // MARK: - Reports
    
    func generateDiagnosticReport() -> String {
        var report = """
        
        ╔══════════════════════════════════════════════════════════════╗
        ║                    DIAGNOSTIC REPORT                         ║
        ╚══════════════════════════════════════════════════════════════╝
        
        """
        
        // Event summary
        let errorCount = events.filter { $0.level == .error || $0.level == .critical }.count
        let warningCount = events.filter { $0.level == .warning }.count
        
        report += """
        Events:
          Total: \(events.count)
          Errors: \(errorCount)
          Warnings: \(warningCount)
        
        """
        
        // Recent errors
        let recentErrors = events.filter { $0.level == .error || $0.level == .critical }.suffix(5)
        if !recentErrors.isEmpty {
            report += "Recent Errors:\n"
            for event in recentErrors {
                report += "  • \(event.message) [\(event.category)]\n"
            }
            report += "\n"
        }
        
        // Performance summary
        if !performanceMetrics.isEmpty {
            report += "Performance Metrics:\n"
            for (operation, _) in performanceMetrics.sorted(by: { $0.key < $1.key }) {
                if let stats = getPerformanceStats(operation: operation) {
                    report += "  \(operation): avg \(String(format: "%.2fms", stats.avg * 1000))\n"
                }
            }
            report += "\n"
        }
        
        return report
    }
    
    func saveReport(to path: String) throws {
        let report = generateDiagnosticReport()
        try report.write(toFile: path, atomically: true, encoding: .utf8)
        log(.info, category: .metal, message: "Report saved", context: ["path": path])
    }
    
    // MARK: - Helper Class
    
    class PerformanceTimer {
        let agent: DebugAgent
        let operation: String
        let startTime: Date
        
        init(agent: DebugAgent, operation: String) {
            self.agent = agent
            self.operation = operation
            self.startTime = Date()
        }
        
        func stop() {
            let duration = Date().timeIntervalSince(startTime)
            agent.recordTiming(operation: operation, duration: duration)
        }
    }
}
