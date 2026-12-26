#!/usr/bin/env bash
# Builds the Rust translation library for the supported targets and places the
# resulting library where Flutter expects it.
#
# Requirements per target:
#   Android: rustup targets aarch64-linux-android armv7-linux-androideabi x86_64-linux-android,
#            cargo-ndk, Android NDK
#   Linux:   host toolchain
#   Windows: x86_64-pc-windows-msvc (run on Windows)
#   macOS:   aarch64-apple-darwin and/or x86_64-apple-darwin (run on macOS)
#   iOS:     aarch64-apple-ios aarch64-apple-ios-sim (run on macOS)
#
# Portable CPU build: never pass -C target-cpu=native or +avx2 here, so the
# library runs on x86_64 CPUs without AVX2 and does not crash.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

case "${1:-linux}" in
  linux)
    cargo build --release --manifest-path rust/Cargo.toml
    echo "built rust/target/release/libgatewan_translate.so"
    ;;
  android)
    : "${ANDROID_NDK_HOME:?set ANDROID_NDK_HOME}"
    mkdir -p android/app/src/main/jniLibs
    cd rust
    cargo ndk -t arm64-v8a -t armeabi-v7a -t x86_64 \
      -o "$ROOT/android/app/src/main/jniLibs" build --release
    echo "built android/app/src/main/jniLibs/<abi>/libgatewan_translate.so"
    ;;
  windows)
    cargo build --release --manifest-path rust/Cargo.toml
    echo "built rust/target/release/gatewan_translate.dll"
    ;;
  macos)
    cargo build --release --manifest-path rust/Cargo.toml
    echo "built rust/target/release/libgatewan_translate.dylib"
    ;;
  ios)
    rustup target add aarch64-apple-ios aarch64-apple-ios-sim
    cargo build --release --manifest-path rust/Cargo.toml --target aarch64-apple-ios
    cargo build --release --manifest-path rust/Cargo.toml --target aarch64-apple-ios-sim
    echo "built rust staticlibs (link them into the Runner target in Xcode; see docs/TRANSLATION_REPORT.md)"
    ;;
  *)
    echo "usage: $0 [linux|android|windows|macos|ios]" >&2
    exit 2
    ;;
esac
