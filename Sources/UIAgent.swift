import SwiftUI
import Metal
import Charts

// MARK: - UI Agent
// Provides interactive visualization and control of the poker solver

@available(macOS 13.0, *)
struct PokerSolverUI: View {
    @StateObject private var viewModel = SolverViewModel()
    @StateObject private var pokerViewModel = PokerSolverViewModel()

    var body: some View {
        TabView(selection: $viewModel.selectedTab) {
            PokerSolverView(viewModel: pokerViewModel)
                .tabItem {
                    Label("Poker Solver", systemImage: "brain.head.profile")
                }
                .tag(0)

            NavigationSplitView {
                SidebarView(viewModel: viewModel)
                    .frame(minWidth: 250)
            } detail: {
                TabView {
                    DashboardView(viewModel: viewModel)
                        .tabItem {
                            Label("Dashboard", systemImage: "chart.line.uptrend.xyaxis")
                        }

                    VisualizationView(viewModel: viewModel)
                        .tabItem {
                            Label("Visualization", systemImage: "chart.bar.fill")
                        }

                    DiagnosticsView(viewModel: viewModel)
                        .tabItem {
                            Label("Diagnostics", systemImage: "stethoscope")
                        }
                }
            }
            .tabItem {
                Label("Advanced", systemImage: "gear")
            }
            .tag(1)
        }
        .frame(minWidth: 1200, minHeight: 800)
    }
}

// MARK: - Sidebar
@available(macOS 13.0, *)
struct SidebarView: View {
    @ObservedObject var viewModel: SolverViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Status
            GroupBox("Status") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Circle()
                            .fill(viewModel.isRunning ? Color.green : Color.gray)
                            .frame(width: 8, height: 8)
                        Text(viewModel.isRunning ? "Running" : "Stopped")
                            .font(.caption)
                    }
                    
                    if let device = viewModel.metalDevice {
                        Text(device)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            // Quick stats
            GroupBox("Statistics") {
                VStack(alignment: .leading, spacing: 8) {
                    StatRow(label: "Iterations", value: "\(viewModel.currentIteration)")
                    StatRow(label: "Speed", value: String(format: "%.0f iter/s", viewModel.iterationsPerSecond))
                    StatRow(label: "Info Sets", value: "\(viewModel.numInfoSets)")
                    StatRow(label: "Actions", value: "\(viewModel.numActions)")
                }
            }
            
            Spacer()
            
            // Control buttons
            VStack(spacing: 10) {
                if viewModel.isRunning {
                    Button(action: { viewModel.stop() }) {
                        Label("Stop", systemImage: "stop.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                } else {
                    Button(action: { viewModel.start() }) {
                        Label("Start", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
                
                Button(action: { viewModel.reset() }) {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(viewModel.isRunning)
            }
        }
        .padding()
    }
}

@available(macOS 13.0, *)
struct StatRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label + ":")
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.caption)
                .bold()
        }
    }
}

// MARK: - Dashboard
@available(macOS 13.0, *)
struct DashboardView: View {
    @ObservedObject var viewModel: SolverViewModel
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Performance chart
                GroupBox("Performance Over Time") {
                    if #available(macOS 13.0, *) {
                        Chart(viewModel.performanceHistory) { point in
                            LineMark(
                                x: .value("Time", point.timestamp),
                                y: .value("Iter/s", point.iterationsPerSecond)
                            )
                            .foregroundStyle(.blue)
                        }
                        .frame(height: 200)
                    }
                }
                
                // Strategy convergence
                GroupBox("Strategy Convergence") {
                    if #available(macOS 13.0, *) {
                        Chart(viewModel.convergenceData) { point in
                            LineMark(
                                x: .value("Iteration", point.iteration),
                                y: .value("Value", point.value)
                            )
                            .foregroundStyle(point.color)
                        }
                        .frame(height: 200)
                    }
                }
                
                // Info sets grid
                GroupBox("Info Set Strategies (First 10)") {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 10) {
                        ForEach(viewModel.topStrategies.prefix(10), id: \.infoSetId) { strategy in
                            StrategyCard(strategy: strategy)
                        }
                    }
                }
            }
            .padding()
        }
    }
}

@available(macOS 13.0, *)
struct StrategyCard: View {
    let strategy: InfoSetStrategy
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Info Set \(strategy.infoSetId)")
                .font(.caption)
                .bold()
            
            ForEach(0..<strategy.probabilities.count, id: \.self) { i in
                HStack {
                    Text("Action \(i):")
                        .font(.caption2)
                    Spacer()
                    Text(String(format: "%.1f%%", strategy.probabilities[i] * 100))
                        .font(.caption2)
                        .bold()
                }
            }
        }
        .padding(8)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

// MARK: - Configuration
@available(macOS 13.0, *)
struct ConfigurationView: View {
    @ObservedObject var viewModel: SolverViewModel
    
    var body: some View {
        Form {
            Section("Problem Size") {
                Stepper("Info Sets: \(viewModel.configNumInfoSets)", 
                       value: $viewModel.configNumInfoSets, 
                       in: 10...100000, 
                       step: 100)
                
                Stepper("Actions: \(viewModel.configNumActions)",
                       value: $viewModel.configNumActions,
                       in: 2...10)
            }
            
            Section("Algorithm") {
                Picker("CFR Variant", selection: $viewModel.cfrVariant) {
                    Text("Vanilla CFR").tag(0)
                    Text("CFR+").tag(1)
                    Text("Monte Carlo CFR").tag(2)
                }
                
                Slider(value: $viewModel.learningRate, in: 0.01...1.0) {
                    Text("Learning Rate: \(String(format: "%.2f", viewModel.learningRate))")
                }
            }
            
            Section("Performance") {
                Picker("Update Frequency", selection: $viewModel.updateFrequency) {
                    Text("Real-time").tag(1)
                    Text("Every 10 iterations").tag(10)
                    Text("Every 100 iterations").tag(100)
                }
                
                Toggle("Enable Profiling", isOn: $viewModel.enableProfiling)
            }
            
            Section {
                Button("Apply Configuration") {
                    viewModel.applyConfiguration()
                }
                .disabled(viewModel.isRunning)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

// MARK: - Visualization
@available(macOS 13.0, *)
struct VisualizationView: View {
    @ObservedObject var viewModel: SolverViewModel
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Heatmap of strategies
                GroupBox("Strategy Heatmap") {
                    StrategyHeatmap(data: viewModel.strategyMatrix)
                        .frame(height: 400)
                }
                
                // Action distribution
                GroupBox("Action Distribution") {
                    if #available(macOS 13.0, *) {
                        Chart(viewModel.actionDistribution) { item in
                            BarMark(
                                x: .value("Action", item.actionName),
                                y: .value("Frequency", item.frequency)
                            )
                            .foregroundStyle(by: .value("Action", item.actionName))
                        }
                        .frame(height: 200)
                    }
                }
                
                // Regret evolution
                GroupBox("Regret Evolution") {
                    if #available(macOS 13.0, *) {
                        Chart(viewModel.regretHistory) { point in
                            LineMark(
                                x: .value("Iteration", point.iteration),
                                y: .value("Total Regret", point.totalRegret)
                            )
                        }
                        .frame(height: 200)
                    }
                }
            }
            .padding()
        }
    }
}

@available(macOS 13.0, *)
struct StrategyHeatmap: View {
    let data: [[Float]]
    
    var body: some View {
        GeometryReader { geometry in
            let cellWidth = geometry.size.width / CGFloat(max(data.first?.count ?? 1, 1))
            let cellHeight = geometry.size.height / CGFloat(max(data.count, 1))
            
            Canvas { context, size in
                for (i, row) in data.enumerated() {
                    for (j, value) in row.enumerated() {
                        let rect = CGRect(
                            x: CGFloat(j) * cellWidth,
                            y: CGFloat(i) * cellHeight,
                            width: cellWidth,
                            height: cellHeight
                        )
                        
                        let color = Color(
                            red: Double(value),
                            green: 0,
                            blue: 1.0 - Double(value)
                        )
                        
                        context.fill(Path(rect), with: .color(color))
                    }
                }
            }
        }
    }
}

// MARK: - Diagnostics
@available(macOS 13.0, *)
struct DiagnosticsView: View {
    @ObservedObject var viewModel: SolverViewModel
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                GroupBox("System Information") {
                    VStack(alignment: .leading, spacing: 8) {
                        InfoRow(label: "Metal Device", value: viewModel.metalDevice ?? "N/A")
                        InfoRow(label: "Memory Usage", value: viewModel.memoryUsage)
                        InfoRow(label: "GPU Utilization", value: viewModel.gpuUtilization)
                    }
                }
                
                GroupBox("Performance Metrics") {
                    VStack(alignment: .leading, spacing: 8) {
                        InfoRow(label: "Avg Iteration Time", value: String(format: "%.2fms", viewModel.avgIterationTime))
                        InfoRow(label: "Min Iteration Time", value: String(format: "%.2fms", viewModel.minIterationTime))
                        InfoRow(label: "Max Iteration Time", value: String(format: "%.2fms", viewModel.maxIterationTime))
                    }
                }
                
                GroupBox("Debug Log") {
                    ScrollView {
                        Text(viewModel.debugLog)
                            .font(.system(.caption, design: .monospaced))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 300)
                }
                
                HStack {
                    Button("Export Diagnostics") {
                        viewModel.exportDiagnostics()
                    }
                    
                    Button("Clear Log") {
                        viewModel.clearLog()
                    }
                }
            }
            .padding()
        }
    }
}

@available(macOS 13.0, *)
struct InfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label + ":")
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .bold()
        }
    }
}

// MARK: - View Model
@available(macOS 13.0, *)
class SolverViewModel: ObservableObject {
    @Published var isRunning = false
    @Published var currentIteration = 0
    @Published var iterationsPerSecond: Double = 0
    @Published var selectedTab = 0
    
    // Configuration
    @Published var configNumInfoSets = 1000
    @Published var configNumActions = 3
    @Published var cfrVariant = 0
    @Published var learningRate: Double = 1.0
    @Published var updateFrequency = 10
    @Published var enableProfiling = false
    
    // Data
    @Published var numInfoSets = 1000
    @Published var numActions = 3
    @Published var metalDevice: String?
    @Published var performanceHistory: [PerformancePoint] = []
    @Published var convergenceData: [ConvergencePoint] = []
    @Published var topStrategies: [InfoSetStrategy] = []
    @Published var strategyMatrix: [[Float]] = []
    @Published var actionDistribution: [ActionDistItem] = []
    @Published var regretHistory: [RegretPoint] = []
    @Published var memoryUsage = "0 MB"
    @Published var gpuUtilization = "0%"
    @Published var avgIterationTime: Double = 0
    @Published var minIterationTime: Double = 0
    @Published var maxIterationTime: Double = 0
    @Published var debugLog = ""
    
    private var solver: CFRSolver?
    private var device: MTLDevice?
    private var timer: Timer?
    
    init() {
        initializeMetal()
        generateMockData()
    }
    
    private func initializeMetal() {
        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue() else {
            return
        }
        
        self.device = device
        self.metalDevice = device.name
        
        solver = CFRSolver(device: device, commandQueue: queue,
                          numInfoSets: numInfoSets, numActions: numActions)
    }
    
    func start() {
        isRunning = true
        
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.runIterations()
        }
    }
    
    func stop() {
        isRunning = false
        timer?.invalidate()
        timer = nil
    }
    
    func reset() {
        currentIteration = 0
        performanceHistory.removeAll()
        convergenceData.removeAll()
        initializeMetal()
    }
    
    func applyConfiguration() {
        numInfoSets = configNumInfoSets
        numActions = configNumActions
        reset()
    }
    
    private func runIterations() {
        guard let solver = solver else { return }
        
        let startTime = Date()
        
        for _ in 0..<updateFrequency {
            solver.runIteration()
            currentIteration += 1
        }
        
        let duration = Date().timeIntervalSince(startTime)
        iterationsPerSecond = Double(updateFrequency) / duration
        
        updateData()
    }
    
    private func updateData() {
        // Update performance history
        performanceHistory.append(PerformancePoint(
            timestamp: Date(),
            iterationsPerSecond: iterationsPerSecond
        ))
        
        if performanceHistory.count > 100 {
            performanceHistory.removeFirst()
        }
        
        // Update strategies
        if let solver = solver {
            let strategy = solver.getAverageStrategy()
            updateStrategies(strategy)
        }
    }
    
    private func updateStrategies(_ strategy: [Float]) {
        topStrategies.removeAll()
        
        for i in 0..<min(10, numInfoSets) {
            let baseIdx = i * numActions
            var probs: [Float] = []
            for a in 0..<numActions {
                probs.append(strategy[baseIdx + a])
            }
            
            topStrategies.append(InfoSetStrategy(
                infoSetId: i,
                probabilities: probs
            ))
        }
    }
    
    private func generateMockData() {
        // Generate some mock data for visualization
        for i in 0..<3 {
            actionDistribution.append(ActionDistItem(
                actionName: "Action \(i)",
                frequency: Double.random(in: 0.2...0.4)
            ))
        }
        
        for i in 0..<50 {
            regretHistory.append(RegretPoint(
                iteration: i,
                totalRegret: Double.random(in: -10...10)
            ))
        }
    }
    
    func exportDiagnostics() {
        // Export diagnostics to file
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = "diagnostics.txt"
        
        panel.begin { response in
            if response == .OK, let url = panel.url {
                try? self.debugLog.write(to: url, atomically: true, encoding: .utf8)
            }
        }
    }
    
    func clearLog() {
        debugLog = ""
    }
}

// MARK: - Data Models

struct PerformancePoint: Identifiable {
    let id = UUID()
    let timestamp: Date
    let iterationsPerSecond: Double
}

struct ConvergencePoint: Identifiable {
    let id = UUID()
    let iteration: Int
    let value: Double
    let color: Color
}

struct InfoSetStrategy: Identifiable {
    let id = UUID()
    let infoSetId: Int
    let probabilities: [Float]
}

struct ActionDistItem: Identifiable {
    let id = UUID()
    let actionName: String
    let frequency: Double
}

struct RegretPoint: Identifiable {
    let id = UUID()
    let iteration: Int
    let totalRegret: Double
}
