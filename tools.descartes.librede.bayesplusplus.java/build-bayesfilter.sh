#!/bin/bash
# Script to download and build BayesFilter library for macOS ARM64

set -e

INSTALL_DIR="${1:-/opt/homebrew/opt/bayesfilter}"
TEMP_DIR="/tmp/bayesfilter-build"

echo "Building BayesFilter for macOS ARM64"
echo "Install directory: $INSTALL_DIR"

# Create temp directory
mkdir -p "$TEMP_DIR"
cd "$TEMP_DIR"

# Try multiple sources for BayesFilter
echo "Attempting to download BayesFilter..."

# Method 1: Try direct download from SourceForge (may require manual download)
echo "Method 1: Direct SourceForge download"
curl -L "https://sourceforge.net/projects/bayesfilter/files/BayesFilter/1.4/BayesFilter-1.4.tar.gz" -o BayesFilter-1.4.tar.gz 2>&1 | grep -v "%" || true

if file BayesFilter-1.4.tar.gz 2>/dev/null | grep -q "gzip"; then
    echo "✓ Successfully downloaded BayesFilter"
    tar -xzf BayesFilter-1.4.tar.gz
    cd BayesFilter-1.4
else
    echo "✗ Direct download failed (SourceForge returns HTML)"
    echo ""
    echo "Please manually download BayesFilter:"
    echo "1. Visit: https://sourceforge.net/projects/bayesfilter/files/BayesFilter/"
    echo "2. Download BayesFilter-1.4.tar.gz"
    echo "3. Extract it to: $TEMP_DIR"
    echo "4. Then run this script again"
    echo ""
    echo "Or use this command after manual download:"
    echo "  cd $TEMP_DIR && tar -xzf BayesFilter-1.4.tar.gz && cd BayesFilter-1.4"
    exit 1
fi

# Build BayesFilter
echo "Building BayesFilter..."
if [ -f Makefile ]; then
    make clean || true
    make CXX=clang++ CXXFLAGS="-O2 -arch arm64 -std=c++11"
elif [ -f configure ]; then
    ./configure --prefix="$INSTALL_DIR" CXX=clang++ CXXFLAGS="-O2 -arch arm64"
    make
    make install
elif [ -f CMakeLists.txt ]; then
    mkdir -p build
    cd build
    cmake .. -DCMAKE_INSTALL_PREFIX="$INSTALL_DIR" -DCMAKE_CXX_COMPILER=clang++ -DCMAKE_OSX_ARCHITECTURES=arm64
    make
    make install
else
    echo "Unknown build system. Please build manually and install to: $INSTALL_DIR"
    echo "Required structure:"
    echo "  $INSTALL_DIR/include/BayesFilter/bayesFlt.hpp"
    echo "  $INSTALL_DIR/include/BayesFilter/covFlt.hpp"
    echo "  $INSTALL_DIR/lib/libBayesFilter.dylib"
    exit 1
fi

echo ""
echo "✓ BayesFilter built successfully!"
echo "Installation directory: $INSTALL_DIR"
echo ""
echo "Next steps:"
echo "1. Update tools.descartes.librede.bayesplusplus.java/native/macosx/gcc.properties:"
echo "   bayesplusplus.dir = $INSTALL_DIR"
echo ""
echo "2. Build BayesPlusPlus wrapper:"
echo "   cd tools.descartes.librede.bayesplusplus.java"
echo "   ant -f cpp-build.xml"
echo ""
echo "3. Copy the library:"
echo "   cp build/libBayesPlusPlus.dylib os/macosx/aarch64/"

