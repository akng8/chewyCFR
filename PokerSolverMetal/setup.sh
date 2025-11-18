#!/bin/bash

echo "===================================="
echo "Poker Solver Metal - Setup"
echo "===================================="
echo ""

# Check if we're on macOS
if [[ "$(uname)" != "Darwin" ]]; then
    echo "❌ Error: This project requires macOS with Apple Silicon"
    exit 1
fi

echo "✅ Running on macOS"

# Check for Apple Silicon
ARCH=$(uname -m)
if [[ "$ARCH" != "arm64" ]]; then
    echo "⚠️  Warning: This project is optimized for Apple Silicon (ARM64)"
    echo "   Detected architecture: $ARCH"
    echo ""
fi

# Check Swift version
echo "Checking Swift version..."
if ! command -v swift &> /dev/null; then
    echo "❌ Error: Swift not found. Please install Xcode Command Line Tools:"
    echo "   xcode-select --install"
    exit 1
fi

SWIFT_VERSION=$(swift --version | head -n 1)
echo "✅ Found: $SWIFT_VERSION"
echo ""

# Check Metal support
echo "Checking Metal support..."
if system_profiler SPDisplaysDataType | grep -q "Metal"; then
    echo "✅ Metal is supported"
    
    # Show GPU info
    echo ""
    echo "GPU Information:"
    system_profiler SPDisplaysDataType | grep "Chipset Model:" | head -n 1
else
    echo "⚠️  Could not verify Metal support"
fi

echo ""
echo "===================================="
echo "Building project..."
echo "===================================="
echo ""

# Build the project
swift build -c release

if [ $? -eq 0 ]; then
    echo ""
    echo "===================================="
    echo "✅ Setup complete!"
    echo "===================================="
    echo ""
    echo "Run the solver with:"
    echo "  make run-release"
    echo ""
    echo "Or directly with:"
    echo "  swift run -c release"
    echo ""
    echo "See README.md for more information"
else
    echo ""
    echo "❌ Build failed. Please check the error messages above."
    exit 1
fi
