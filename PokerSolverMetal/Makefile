.PHONY: build run clean release debug install test benchmark ui debug-mode

# Default target
all: build

# Build in debug mode
build:
	@echo "Building Poker Solver (Debug)..."
	swift build

# Build in release mode (optimized)
release:
	@echo "Building Poker Solver (Release)..."
	swift build -c release

# Run the solver (default benchmark mode)
run:
	@echo "Running Poker Solver..."
	swift run

# Run optimized version
run-release:
	@echo "Running Poker Solver (Release)..."
	swift run -c release -- --benchmark

# Run unit tests with Test Agent
test:
	@echo "Running Test Agent..."
	swift run -c release -- --test

# Run benchmarks with Debug Agent
benchmark:
	@echo "Running Benchmark with Debug Agent..."
	swift run -c release -- --benchmark

# Run in debug mode with full diagnostics
debug-mode:
	@echo "Running Debug Mode..."
	swift run -c release -- --debug

# Launch UI Agent (requires macOS 13.0+)
ui:
	@echo "Launching UI Agent..."
	swift run -c release -- --ui

# Clean build artifacts
clean:
	@echo "Cleaning build artifacts..."
	swift package clean
	rm -rf .build

# Install to /usr/local/bin (requires sudo)
install: release
	@echo "Installing poker-solver..."
	sudo cp .build/release/poker-solver /usr/local/bin/
	@echo "Installed! Run with: poker-solver --benchmark"

# Show build info
info:
	@echo "System Information:"
	@sysctl -n machdep.cpu.brand_string
	@echo ""
	@swift --version
	@echo ""
	@echo "Metal Devices:"
	@system_profiler SPDisplaysDataType | grep "Chipset Model:" || echo "Run on macOS to see GPU info"

# Run with profiling (requires Xcode)
profile:
	@echo "Building with profiling enabled..."
	swift build -c release -Xswiftc -profile-generate
	@echo "Run the binary and then use 'swift build -c release -Xswiftc -profile-use' for PGO"

# Run benchmarks only
bench: benchmark

# Quick test
quick-test:
	@echo "Running quick tests..."
	swift run -- --test

# Help target
help:
	@echo "Poker Solver - Metal Edition with Agents"
	@echo ""
	@echo "Available targets:"
	@echo "  make build        - Build in debug mode"
	@echo "  make release      - Build in release mode (optimized)"
	@echo "  make run          - Run the solver (default: benchmark)"
	@echo "  make run-release  - Run the solver (optimized benchmark)"
	@echo ""
	@echo "Agent Modes:"
	@echo "  make test         - Run Test Agent (unit tests)"
	@echo "  make benchmark    - Run Debug Agent (performance tests)"
	@echo "  make debug-mode   - Run Debug Mode (full diagnostics)"
	@echo "  make ui           - Launch UI Agent (visual interface)"
	@echo ""
	@echo "Utility:"
	@echo "  make clean        - Remove build artifacts"
	@echo "  make install      - Install to /usr/local/bin"
	@echo "  make info         - Show system and Metal info"
	@echo "  make help         - Show this help"
	@echo ""
	@echo "Examples:"
	@echo "  make test         # Run all unit tests"
	@echo "  make benchmark    # Benchmark different sizes"
	@echo "  make ui           # Launch visual interface"
	@echo "  make debug-mode   # Debug with full monitoring"
