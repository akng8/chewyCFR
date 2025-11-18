import SwiftUI

// MARK: - Scenario Debug View
// Visual interface for running and viewing CFR debugging scenarios

@available(macOS 13.0, *)
struct ScenarioDebugView: View {
    @ObservedObject var viewModel: PokerSolverViewModel

    @State private var selectedScenario: Int = 0
    @State private var iterations: Int = 1000
    @State private var isRunning: Bool = false
    @State private var results: [ScenarioTestResult] = []
    @State private var currentProgress: Double = 0.0
    @State private var showResults: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(spacing: 8) {
                Text("CFR Scenario Debugger")
                    .font(.title2)
                    .fontWeight(.bold)

                Text("Test your 2-7 Single Draw solver with predefined scenarios")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(Color.blue.opacity(0.1))

            HSplitView {
                // Left panel: Scenario list
                VStack(alignment: .leading, spacing: 12) {
                    Text("Test Scenarios")
                        .font(.headline)
                        .padding(.horizontal)

                    ScrollView {
                        VStack(spacing: 8) {
                            ForEach(0..<GameScenarios.allScenarios.count, id: \.self) { index in
                                scenarioCard(index: index)
                            }
                        }
                        .padding(.horizontal)
                    }

                    Divider()

                    // Settings
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Settings")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        HStack {
                            Text("Iterations:")
                            Spacer()
                            TextField("", value: $iterations, format: .number)
                                .frame(width: 80)
                                .textFieldStyle(.roundedBorder)
                        }
                        .font(.caption)
                    }
                    .padding()

                    // Action buttons
                    VStack(spacing: 8) {
                        Button(action: runSelectedScenario) {
                            HStack {
                                Image(systemName: "play.circle.fill")
                                Text("Run Selected Scenario")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(isRunning)

                        Button(action: runAllScenarios) {
                            HStack {
                                Image(systemName: "play.square.stack.fill")
                                Text("Run All Scenarios")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .disabled(isRunning)

                        Button(action: runQuickTest) {
                            HStack {
                                Image(systemName: "bolt.circle.fill")
                                Text("Quick Test (100 iter)")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .disabled(isRunning)
                    }
                    .padding()
                }
                .frame(minWidth: 350, maxWidth: 400)

                // Right panel: Results
                VStack(spacing: 0) {
                    if isRunning {
                        runningView
                    } else if results.isEmpty {
                        emptyStateView
                    } else {
                        resultsView
                    }
                }
                .frame(minWidth: 500)
            }
        }
    }

    @ViewBuilder
    private func scenarioCard(index: Int) -> some View {
        let scenarioInfo = getScenarioInfo(index: index)
        let result = results.first(where: { $0.scenarioIndex == index })

        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(scenarioInfo.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)

                Spacer()

                if let result = result {
                    Image(systemName: result.passed ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundColor(result.passed ? .green : .red)
                }
            }

            Text(scenarioInfo.shortDescription)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .padding(10)
        .background(selectedScenario == index ? Color.blue.opacity(0.2) : Color.gray.opacity(0.1))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(selectedScenario == index ? Color.blue : Color.clear, lineWidth: 2)
        )
        .onTapGesture {
            selectedScenario = index
        }
    }

    private var runningView: some View {
        VStack(spacing: 20) {
            Spacer()

            ProgressView(value: currentProgress) {
                Text("Running Scenario Tests...")
                    .font(.headline)
            }
            .progressViewStyle(.linear)
            .frame(maxWidth: 400)

            Text("\(Int(currentProgress * 100))% Complete")
                .font(.caption)
                .foregroundColor(.secondary)

            Spacer()
        }
        .padding()
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()

            Image(systemName: "play.circle")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("No Test Results Yet")
                .font(.title3)
                .fontWeight(.semibold)

            Text("Select a scenario and click 'Run' to start debugging")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Spacer()
        }
        .padding()
    }

    private var resultsView: some View {
        VStack(spacing: 0) {
            // Summary header
            HStack(spacing: 20) {
                let passed = results.filter({ $0.passed }).count
                let failed = results.filter({ !$0.passed }).count

                VStack(spacing: 4) {
                    Text("\(results.count)")
                        .font(.title)
                        .fontWeight(.bold)
                    Text("Total")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Divider()
                    .frame(height: 40)

                VStack(spacing: 4) {
                    Text("\(passed)")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    Text("Passed")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Divider()
                    .frame(height: 40)

                VStack(spacing: 4) {
                    Text("\(failed)")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(failed > 0 ? .red : .secondary)
                    Text("Failed")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .background(Color.gray.opacity(0.05))

            Divider()

            // Results list
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(results) { result in
                        resultCard(result: result)
                    }
                }
                .padding()
            }

            // Bottom actions
            HStack {
                Button("Clear Results") {
                    results = []
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("Export Report") {
                    exportResults()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .background(Color.gray.opacity(0.05))
        }
    }

    @ViewBuilder
    private func resultCard(result: ScenarioTestResult) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: result.passed ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .foregroundColor(result.passed ? .green : .red)
                    .font(.title3)

                Text(result.scenarioName)
                    .font(.headline)

                Spacer()

                Text(String(format: "%.4f BB/hand", result.exploitability))
                    .font(.caption)
                    .foregroundColor(result.exploitability < 0.01 ? .green : (result.exploitability < 0.1 ? .orange : .red))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(4)
            }

            if !result.passed {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Validation Failures:")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.red)

                    ForEach(result.failures, id: \.self) { failure in
                        HStack(alignment: .top, spacing: 4) {
                            Text("•")
                            Text(failure)
                                .font(.caption)
                        }
                    }
                }
                .padding(.leading)
            }

            HStack {
                Text("\(result.iterations) iterations")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Text("Completed \(result.timestamp, style: .time)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(result.passed ? Color.green.opacity(0.05) : Color.red.opacity(0.05))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(result.passed ? Color.green.opacity(0.3) : Color.red.opacity(0.3), lineWidth: 1)
        )
    }

    // MARK: - Actions

    private func runSelectedScenario() {
        isRunning = true
        currentProgress = 0.0

        Task {
            let result = await runScenario(index: selectedScenario, iterations: iterations)

            await MainActor.run {
                results.append(result)
                currentProgress = 1.0
                isRunning = false
            }
        }
    }

    private func runAllScenarios() {
        isRunning = true
        currentProgress = 0.0
        results = []

        Task {
            let scenarioCount = GameScenarios.allScenarios.count
            for i in 0..<scenarioCount {
                let result = await runScenario(index: i, iterations: iterations)

                await MainActor.run {
                    results.append(result)
                    currentProgress = Double(i + 1) / Double(scenarioCount)
                }
            }

            await MainActor.run {
                isRunning = false
            }
        }
    }

    private func runQuickTest() {
        isRunning = true
        currentProgress = 0.0
        results = []

        Task {
            // Run first 3 scenarios with 100 iterations
            for i in 0..<3 {
                let result = await runScenario(index: i, iterations: 100)

                await MainActor.run {
                    results.append(result)
                    currentProgress = Double(i + 1) / 3.0
                }
            }

            await MainActor.run {
                isRunning = false
            }
        }
    }

    private func runScenario(index: Int, iterations: Int) async -> ScenarioTestResult {
        // Run actual scenario using GameScenarios
        let scenario = GameScenarios.allScenarios[index]

        // Run on a background thread, but ensure it can handle Metal initialization
        // Note: We run this with cooperative threading to allow Metal device creation
        let result = await Task {
            GameScenarios.runScenario(
                scenario,
                iterations: iterations,
                verbose: false  // Don't print to console from GUI
            )
        }.value

        // Convert validation results to failure messages
        let failures = result.validationResults
            .filter { !$0.passed }
            .map { $0.message }

        return ScenarioTestResult(
            scenarioIndex: index,
            scenarioName: scenario.name,
            passed: result.allValidationsPassed,
            exploitability: result.finalExploitability,
            iterations: iterations,
            failures: failures,
            timestamp: Date()
        )
    }

    private func exportResults() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = "scenario_test_results.txt"

        panel.begin { response in
            if response == .OK, let url = panel.url {
                let report = generateReport()
                try? report.write(to: url, atomically: true, encoding: .utf8)
            }
        }
    }

    private func generateReport() -> String {
        var report = """
        CFR Scenario Test Results
        =========================
        Generated: \(Date())

        Summary:
        - Total Scenarios: \(results.count)
        - Passed: \(results.filter({ $0.passed }).count)
        - Failed: \(results.filter({ !$0.passed }).count)


        """

        for result in results {
            report += """

            \(result.scenarioName)
            \(String(repeating: "-", count: result.scenarioName.count))
            Status: \(result.passed ? "PASSED ✅" : "FAILED ❌")
            Exploitability: \(String(format: "%.4f", result.exploitability)) BB/hand
            Iterations: \(result.iterations)

            """

            if !result.failures.isEmpty {
                report += "Failures:\n"
                for failure in result.failures {
                    report += "  - \(failure)\n"
                }
            }
        }

        return report
    }

    // MARK: - Helpers

    private func getScenarioInfo(index: Int) -> (name: String, shortDescription: String) {
        guard index >= 0 && index < GameScenarios.allScenarios.count else {
            return ("Unknown Scenario", "")
        }

        let scenario = GameScenarios.allScenarios[index]

        // Extract first line of description as short description
        let shortDescription = scenario.description
            .components(separatedBy: "\n")
            .prefix(2)
            .joined(separator: " ")

        return (scenario.name, shortDescription)
    }
}

// MARK: - Supporting Types

struct ScenarioTestResult: Identifiable {
    let id = UUID()
    let scenarioIndex: Int
    let scenarioName: String
    let passed: Bool
    let exploitability: Float
    let iterations: Int
    let failures: [String]
    let timestamp: Date
}

// MARK: - Preview

@available(macOS 13.0, *)
struct ScenarioDebugView_Previews: PreviewProvider {
    static var previews: some View {
        ScenarioDebugView(viewModel: PokerSolverViewModel())
            .frame(width: 1000, height: 700)
    }
}
