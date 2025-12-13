#!/bin/bash
# Complete script to build BayesFilter and BayesPlusPlus for macOS ARM64
# This script automates the entire process once BayesFilter source is available

set -e

INSTALL_DIR="${1:-/opt/homebrew/opt/bayesfilter}"
BAYESFILTER_SOURCE="${2:-/tmp/Bayes++-1.0.0}"

echo "=========================================="
echo "Building BayesFilter and BayesPlusPlus for macOS ARM64"
echo "=========================================="
echo ""
echo "Install directory: $INSTALL_DIR"
echo "BayesFilter source: $BAYESFILTER_SOURCE"
echo ""

# Check if BayesFilter source exists
if [ ! -d "$BAYESFILTER_SOURCE" ]; then
    echo "❌ ERROR: BayesFilter source directory not found: $BAYESFILTER_SOURCE"
    echo ""
    echo "Please download Bayes++ (Bayesian Filtering Classes) manually:"
    echo "  1. Visit: https://web.archive.org/web/20150912000000/http://bayesclasses.sourceforge.net/Bayes++/"
    echo "  2. Download Bayes++-1.0.0.tar.gz or Bayes++-0.9.9.tar.gz"
    echo "  3. Extract it: tar -xzf Bayes++-1.0.0.tar.gz"
    echo "  4. Run this script: ./build-bayesfilter-complete.sh $INSTALL_DIR /tmp/Bayes++-1.0.0"
    exit 1
fi

# Step 1: Build BayesFilter
echo "Step 1: Building BayesFilter C++ library..."
cd "$BAYESFILTER_SOURCE"

# Check for build system
if [ -f "CMakeLists.txt" ]; then
    echo "   Using CMake build system..."
    mkdir -p build && cd build
    cmake .. \
        -DCMAKE_INSTALL_PREFIX="$INSTALL_DIR" \
        -DCMAKE_CXX_COMPILER=clang++ \
        -DCMAKE_OSX_ARCHITECTURES=arm64 \
        -DCMAKE_BUILD_TYPE=Release
    make -j$(sysctl -n hw.ncpu)
    sudo make install
    cd ..
elif [ -f "Makefile" ]; then
    echo "   Using Make build system..."
    make clean || true
    make CXX=clang++ CXXFLAGS="-O2 -arch arm64 -std=c++11"
    sudo make install PREFIX="$INSTALL_DIR"
elif [ -f "configure" ]; then
    echo "   Using configure build system..."
    ./configure --prefix="$INSTALL_DIR" \
        CXX=clang++ \
        CXXFLAGS="-O2 -arch arm64"
    make
    sudo make install
else
    echo "   ⚠️  Unknown build system. Please build manually."
    echo "   Required structure after installation:"
    echo "     $INSTALL_DIR/include/BayesFilter/bayesFlt.hpp"
    echo "     $INSTALL_DIR/include/BayesFilter/covFlt.hpp"
    echo "     $INSTALL_DIR/lib/libBayesFilter.dylib"
    exit 1
fi

# Verify BayesFilter installation
echo ""
echo "Verifying BayesFilter installation..."
if [ ! -f "$INSTALL_DIR/include/BayesFilter/bayesFlt.hpp" ]; then
    echo "   ⚠️  Warning: bayesFlt.hpp not found at expected location"
    echo "   Please check installation and update paths if needed"
fi

if [ ! -f "$INSTALL_DIR/lib/libBayesFilter.dylib" ] && [ ! -f "$INSTALL_DIR/lib/libBayesFilter.a" ]; then
    echo "   ⚠️  Warning: libBayesFilter not found at expected location"
    echo "   Please check installation and update paths if needed"
fi

# Step 2: Update BayesPlusPlus build configuration
echo ""
echo "Step 2: Updating BayesPlusPlus build configuration..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROPERTIES_FILE="$SCRIPT_DIR/native/macosx/gcc.properties"

if [ -f "$PROPERTIES_FILE" ]; then
    # Backup original
    cp "$PROPERTIES_FILE" "$PROPERTIES_FILE.backup"
    
    # Update with BayesFilter paths
    cat > "$PROPERTIES_FILE" <<EOF
make.executable = make
boost.root = /opt/homebrew/opt/boost
bayesplusplus.dir = $INSTALL_DIR
bayesplusplus.lib.dir = \${bayesplusplus.dir}/lib
bayesplusplus.include.dir = \${bayesplusplus.dir}/include
lib.prefix = lib
lib.extension = dylib
EOF
    echo "   ✅ Updated $PROPERTIES_FILE"
else
    echo "   ⚠️  Properties file not found: $PROPERTIES_FILE"
fi

# Step 3: Build BayesPlusPlus wrapper
echo ""
echo "Step 3: Building BayesPlusPlus wrapper library..."
cd "$SCRIPT_DIR"

if [ ! -f "cpp-build.xml" ]; then
    echo "   ❌ ERROR: cpp-build.xml not found"
    exit 1
fi

if ant -f cpp-build.xml; then
    if [ -f "build/libBayesPlusPlus.dylib" ]; then
        mkdir -p os/macosx/aarch64
        cp build/libBayesPlusPlus.dylib os/macosx/aarch64/
        echo "   ✅ BayesPlusPlus wrapper built and copied to os/macosx/aarch64/"
    else
        echo "   ⚠️  Build succeeded but libBayesPlusPlus.dylib not found"
    fi
else
    echo "   ❌ Build failed. Check errors above."
    exit 1
fi

# Step 4: Summary
echo ""
echo "=========================================="
echo "✅ Build Complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "  1. Rebuild LibReDE:"
echo "     cd tools.descartes.librede.releng"
echo "     mvn clean install -DskipTests"
echo ""
echo "  2. Test the Kalman Filter approaches:"
echo "     ./console/librede.sh -c estimation.librede"
echo ""
echo "All 8 approaches should now work! 🎉"

