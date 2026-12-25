#!/usr/bin/env bash
set -euo pipefail

target="${1:-host}"
output="${2:-../../build/native-transferengine}"
module_dir="$(cd "$(dirname "$0")/.." && pwd)"
cd "$module_dir"
mkdir -p "$output"

case "$target" in
  host)
    extension=so
    if [[ "$(uname -s)" == Darwin ]]; then extension=dylib; fi
    go build -buildmode=c-shared -o "$output/libregelmaessig_transfer.$extension" ./cmd/bridge
    ;;
  android)
    : "${ANDROID_NDK_HOME:?Set ANDROID_NDK_HOME to the Flutter Android NDK}"
    case "$(uname -s)" in
      Darwin) host=darwin-x86_64 ;;
      Linux) host=linux-x86_64 ;;
      *) echo "Android native builds require Linux or macOS" >&2; exit 1 ;;
    esac
    for abi in armeabi-v7a arm64-v8a x86_64; do
      case "$abi" in
        armeabi-v7a) arch=arm; triple=armv7a-linux-androideabi ;;
        arm64-v8a) arch=arm64; triple=aarch64-linux-android ;;
        x86_64) arch=amd64; triple=x86_64-linux-android ;;
      esac
      mkdir -p "$output/$abi"
      CC="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/$host/bin/${triple}24-clang" \
        CGO_ENABLED=1 GOOS=android GOARCH="$arch" GOARM=7 \
        go build -trimpath -buildmode=c-shared -ldflags='-extldflags=-Wl,-z,max-page-size=16384' \
        -o "$output/$abi/libregelmaessig_transfer.so" ./cmd/bridge
      # The generated C header belongs outside the APK's JNI source tree.
      mv "$output/$abi/libregelmaessig_transfer.h" "$output/../transfer-$abi.h"
    done
    ;;
  ios)
    GOOS=ios GOARCH=arm64 CGO_ENABLED=1 go build -buildmode=c-archive -o "$output/libregelmaessig_transfer.a" ./cmd/bridge
    ;;
  *)
    echo "usage: $0 host|android|ios [output-directory]" >&2
    exit 2
    ;;
esac
