#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
command -v xcodebuild >/dev/null
command -v cmake >/dev/null
if [ ! -d .build/llama/.git ]; then
 mkdir -p .build
 git clone --depth 1 --branch b5046 https://github.com/ggml-org/llama.cpp.git .build/llama
fi
cmake -S .build/llama -B .build/device -G Xcode \
 -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT=iphoneos -DCMAKE_OSX_ARCHITECTURES=arm64 \
 -DCMAKE_OSX_DEPLOYMENT_TARGET=15.5 -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED=NO \
 -DBUILD_SHARED_LIBS=OFF -DGGML_METAL=OFF -DGGML_ACCELERATE=OFF -DGGML_BLAS=OFF -DGGML_OPENMP=OFF -DGGML_NATIVE=OFF \
 -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_EXAMPLES=OFF -DLLAMA_BUILD_SERVER=OFF -DLLAMA_BUILD_COMMON=OFF
cmake --build .build/device --config Release --target llama
mkdir -p Vendor/include
cp .build/llama/include/*.h .build/llama/ggml/include/*.h Vendor/include/
find .build/device -name '*.a' -print | while IFS= read -r f; do printf '%s\n' "$f"; done > .build/libraries.txt
xcrun libtool -static -o Vendor/libgenesisllama.a -filelist .build/libraries.txt
python3 Tools/make_icon.py
xcodegen generate
