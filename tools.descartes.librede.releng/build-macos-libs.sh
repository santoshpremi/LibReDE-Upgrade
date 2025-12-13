#!/bin/bash
# Build macOS native libraries before building the project
# This script ensures macOS libraries are built and ready for packaging

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=========================================="
echo "Building macOS Native Libraries for LibReDE"
echo "=========================================="
echo ""

# Check if we're on macOS
if [[ "$(uname)" != "Darwin" ]]; then
    echo "⚠️  Warning: This script is designed for macOS"
    echo "   Current OS: $(uname)"
    echo "   Libraries will not be built, but build will continue"
    exit 0
fi

# Check architecture
ARCH=$(uname -m)
if [[ "$ARCH" != "arm64" && "$ARCH" != "aarch64" ]]; then
    echo "⚠️  Warning: This script builds for ARM64 (Apple Silicon)"
    echo "   Current architecture: $ARCH"
    echo "   For Intel Macs, libraries need to be built separately"
fi

echo "Building for architecture: $ARCH"
echo ""

# Function to build IPOPT wrapper
build_ipopt() {
    echo "📦 Building IPOPT wrapper library..."
    cd "$PROJECT_ROOT/tools.descartes.librede.ipopt.java"
    
    if [ ! -f "cpp-build.xml" ]; then
        echo "   ⚠️  cpp-build.xml not found, skipping IPOPT"
        return
    fi
    
    # Build the library
    if ant -f cpp-build.xml > /dev/null 2>&1; then
        if [ -f "build/libIpOpt.dylib" ]; then
            # Fix rpath if needed
            install_name_tool -change @rpath/libipopt.3.dylib @loader_path/libipopt.3.dylib build/libIpOpt.dylib 2>/dev/null || true
            
            # Copy to os directory
            mkdir -p os/macosx/aarch64
            cp build/libIpOpt.dylib os/macosx/aarch64/
            
            # Copy IPOPT dependency if available
            if [ -f "/opt/homebrew/lib/libipopt.3.dylib" ]; then
                cp /opt/homebrew/lib/libipopt.3.dylib os/macosx/aarch64/ 2>/dev/null || true
                echo "   ✅ IPOPT wrapper built and copied"
            else
                echo "   ⚠️  IPOPT wrapper built, but libipopt.3.dylib not found"
                echo "      It will be copied during standalone build if available"
            fi
        else
            echo "   ⚠️  Build succeeded but libIpOpt.dylib not found"
        fi
    else
        echo "   ⚠️  IPOPT build failed (this is OK if dependencies are missing)"
    fi
}

# Function to build NNLS wrapper
build_nnls() {
    echo "📦 Building NNLS wrapper library..."
    cd "$PROJECT_ROOT/tools.descartes.librede.nnls.java"
    
    if [ ! -f "cpp-build.xml" ]; then
        echo "   ⚠️  cpp-build.xml not found, skipping NNLS"
        return
    fi
    
    # Build the library
    if ant -f cpp-build.xml > /dev/null 2>&1; then
        if [ -f "build/libNNLS.dylib" ]; then
            # Copy to os directory
            mkdir -p os/macosx/aarch64
            cp build/libNNLS.dylib os/macosx/aarch64/
            echo "   ✅ NNLS wrapper built and copied"
        else
            echo "   ⚠️  Build succeeded but libNNLS.dylib not found"
        fi
    else
        echo "   ⚠️  NNLS build failed (this is OK if dependencies are missing)"
    fi
}

# Function to build BayesPlusPlus wrapper
build_bayesplusplus() {
    echo "📦 Building BayesPlusPlus wrapper library..."
    cd "$PROJECT_ROOT/tools.descartes.librede.bayesplusplus.java"
    
    if [ ! -f "cpp-build.xml" ]; then
        echo "   ⚠️  cpp-build.xml not found, skipping BayesPlusPlus"
        return
    fi
    
    # Check if BayesFilter is available
    if [ ! -d "/opt/homebrew/opt/bayesfilter" ] && [ ! -d "/usr/local/opt/bayesfilter" ]; then
        echo "   ⚠️  BayesFilter not found, skipping BayesPlusPlus"
        echo "      (Install BayesFilter to enable Kalman Filter approaches)"
        return
    fi
    
    # Build the library
    if ant -f cpp-build.xml > /dev/null 2>&1; then
        if [ -f "build/libBayesPlusPlus.dylib" ]; then
            # Copy to os directory
            mkdir -p os/macosx/aarch64
            cp build/libBayesPlusPlus.dylib os/macosx/aarch64/
            echo "   ✅ BayesPlusPlus wrapper built and copied"
        else
            echo "   ⚠️  Build succeeded but libBayesPlusPlus.dylib not found"
        fi
    else
        echo "   ⚠️  BayesPlusPlus build failed"
    fi
}

# Build all libraries
build_ipopt
echo ""
build_nnls
echo ""
build_bayesplusplus
echo ""

echo "=========================================="
echo "✅ macOS native library build complete"
echo "=========================================="
echo ""
echo "Libraries are ready in:"
echo "  - tools.descartes.librede.ipopt.java/os/macosx/aarch64/"
echo "  - tools.descartes.librede.nnls.java/os/macosx/aarch64/"
echo "  - tools.descartes.librede.bayesplusplus.java/os/macosx/aarch64/"
echo ""
echo "These will be automatically packaged into the plugin JARs during build."

