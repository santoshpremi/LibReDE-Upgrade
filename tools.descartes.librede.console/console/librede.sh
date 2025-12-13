#!/bin/sh
#
# ==============================================
#  LibReDE : Library for Resource Demand Estimation
# ==============================================
#
# (c) Copyright 2013-2018, by Simon Spinner, Johannes Grohmann
#  and Contributors.
#
# Project Info:   http://www.descartes-research.net/
#
# All rights reserved. This software is made available under the terms of the
# Eclipse Public License (EPL) v1.0 as published by the Eclipse Foundation
# http://www.eclipse.org/legal/epl-v10.html
#
# This software is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
# or FITNESS FOR A PARTICULAR PURPOSE. See the Eclipse Public License (EPL)
# for more details.
#
# You should have received a copy of the Eclipse Public License (EPL)
# along with this software; if not visit http://www.eclipse.org or write to
# Eclipse Foundation, Inc., 308 SW First Avenue, Suite 110, Portland, 97204 USA
# Email: license (at) eclipse.org
#
# [Java is a trademark or registered trademark of Sun Microsystems, Inc.
# in the United States and other countries.]
#


# Needed if symbolic link is in the path
if command -v readlink > /dev/null 2>&1 && readlink -f "$0" > /dev/null 2>&1; then
  BASEPATH=$(readlink -f "$0")
else
  # Fallback for macOS which doesn't have GNU readlink
  BASEPATH=$(cd "$(dirname "$0")" && pwd -P)/$(basename "$0")
fi
BASEPATH=$(dirname "$BASEPATH")
BASEPATH=$(dirname "$BASEPATH")

# Build classpath
CLASSPATH=""
for f in $(find "$BASEPATH/lib/plugins" -name '*.jar' 2>/dev/null)
do
  CLASSPATH=$CLASSPATH:$f
done

# Detect OS and architecture
OS=$(uname -s | tr '[:upper:]' '[:lower:]')
ARCH=$(uname -m)

# Determine library path based on OS
if [ "$OS" = "linux" ]; then
  if [ "$ARCH" = "x86_64" ] || [ "$ARCH" = "amd64" ]; then
    LIB_PATH="$BASEPATH/lib/os/linux/x86_64"
  else
    echo "Unsupported Linux architecture: $ARCH"
    exit 1
  fi
elif [ "$OS" = "darwin" ]; then
  # macOS - check for native libraries
  # Eclipse Platform uses "macosx" as OS name
  if [ "$ARCH" = "arm64" ] || [ "$ARCH" = "aarch64" ]; then
    # Apple Silicon (M1/M2/M3)
    if [ -d "$BASEPATH/lib/os/macosx/aarch64" ]; then
      LIB_PATH="$BASEPATH/lib/os/macosx/aarch64"
    elif [ -d "$BASEPATH/lib/os/macosx/x86_64" ]; then
      LIB_PATH="$BASEPATH/lib/os/macosx/x86_64"
      echo "Warning: Using x86_64 libraries on Apple Silicon. Native features may not work optimally."
    else
      LIB_PATH=""
      echo "Warning: No native libraries found for macOS (arm64). Some features may not be available."
    fi
  elif [ "$ARCH" = "x86_64" ]; then
    # Intel Mac
    if [ -d "$BASEPATH/lib/os/macosx/x86_64" ]; then
      LIB_PATH="$BASEPATH/lib/os/macosx/x86_64"
    else
      LIB_PATH=""
      echo "Warning: No native libraries found for macOS (x86_64). Some features may not be available."
    fi
  else
    echo "Unsupported macOS architecture: $ARCH"
    exit 1
  fi
elif [ "$OS" = "mingw" ] || [ "$OS" = "msys" ] || [ "$OS" = "cygwin" ]; then
  if [ "$ARCH" = "x86_64" ] || [ "$ARCH" = "amd64" ]; then
    LIB_PATH="$BASEPATH/lib/os/win32/x86_64"
  elif [ "$ARCH" = "i386" ] || [ "$ARCH" = "i686" ] || [ "$ARCH" = "x86" ]; then
    LIB_PATH="$BASEPATH/lib/os/win32/x86"
  else
    echo "Unsupported Windows architecture: $ARCH"
    exit 1
  fi
else
  echo "Unsupported operating system: $OS"
  exit 1
fi

# Check if Java is available
if ! command -v java > /dev/null 2>&1; then
  echo "Error: Java is not installed or not in PATH"
  exit 1
fi

# Check Java version (must be Java 8 or higher)
JAVA_VERSION=$(java -version 2>&1 | head -1 | cut -d'"' -f2 | sed '/^1\./s///' | cut -d'.' -f1)
if [ -z "$JAVA_VERSION" ]; then
  JAVA_VERSION=$(java -version 2>&1 | head -1 | cut -d'"' -f2 | cut -d'.' -f1)
fi

if [ -n "$JAVA_VERSION" ] && [ "$JAVA_VERSION" -lt 8 ] 2>/dev/null; then
  echo "Error: Java 8 or higher is required. Found Java version: $JAVA_VERSION"
  exit 1
fi

# Run the application
if [ -n "$LIB_PATH" ] && [ -d "$LIB_PATH" ]; then
  java -cp "$CLASSPATH" -Djava.library.path="$LIB_PATH" -Djna.library.path="$LIB_PATH" tools.descartes.librede.frontend.Console "$@"
else
  # Run without native library path (for macOS or if libraries are missing)
  java -cp "$CLASSPATH" tools.descartes.librede.frontend.Console "$@"
fi
