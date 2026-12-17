#!/usr/bin/env bash
# Publish the existing NoaChess C# UCI host as a standalone Android Bionic
# ARM64 NativeAOT executable. Run from any working directory.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$ROOT/src/NoaChess.UCI/NoaChess.UCI.csproj"
NDK_VERSION="27.2.12479018"
OUT_DIR="${1:-$ROOT/artifacts/android-arm64-native-aot}"

if ! command -v dotnet >/dev/null 2>&1; then
  echo "error: .NET SDK 10 is required (dotnet was not found)." >&2
  exit 1
fi

if [[ ! -f "$PROJECT" ]]; then
  echo "error: NoaChess UCI project was not found at: $PROJECT" >&2
  exit 1
fi

NDK_ROOT="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
if [[ -z "$NDK_ROOT" ]]; then
  SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
  if [[ -z "$SDK_ROOT" ]]; then
    echo "error: set ANDROID_NDK_HOME or ANDROID_SDK_ROOT/ANDROID_HOME." >&2
    exit 1
  fi
  NDK_ROOT="$SDK_ROOT/ndk/$NDK_VERSION"
fi

TOOLCHAIN_BIN="$NDK_ROOT/toolchains/llvm/prebuilt/linux-x86_64/bin"
if [[ ! -x "$TOOLCHAIN_BIN/clang" || ! -x "$TOOLCHAIN_BIN/clang++" ]]; then
  echo "error: Android NDK $NDK_VERSION Linux x86_64 LLVM toolchain was not found." >&2
  echo "looked for: $TOOLCHAIN_BIN/clang and $TOOLCHAIN_BIN/clang++" >&2
  exit 1
fi

# IMPORTANT: NativeAOT's Bionic target invokes `clang`/`clang++` itself.
# Put the NDK's REAL compiler binaries first on PATH. Do not create aliases or
# symlinks named clang/clang++ to the API-specific *-clang shell wrappers:
# those wrappers may resolve clang through PATH and recurse into themselves.
export PATH="$TOOLCHAIN_BIN:$PATH"
unset CC CXX

if [[ "$(command -v clang)" != "$TOOLCHAIN_BIN/clang" ]]; then
  echo "error: PATH did not select the Android NDK clang compiler." >&2
  echo "selected: $(command -v clang || true)" >&2
  exit 1
fi
if [[ "$(command -v clang++)" != "$TOOLCHAIN_BIN/clang++" ]]; then
  echo "error: PATH did not select the Android NDK clang++ compiler." >&2
  echo "selected: $(command -v clang++ || true)" >&2
  exit 1
fi

echo "Using Android NDK clang: $(command -v clang)"
echo "Using Android NDK clang++: $(command -v clang++)"
clang --version | head -n 1

if [[ -z "$OUT_DIR" || "$OUT_DIR" == "/" || "$OUT_DIR" == "$ROOT" ]]; then
  echo "error: refusing unsafe publish output directory: '$OUT_DIR'" >&2
  exit 1
fi

mkdir -p "$(dirname "$OUT_DIR")"
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

# linux-bionic-arm64 is the NativeAOT RID for standalone Android command-line
# executables. The Android NDK toolchain is selected through PATH above.
dotnet publish "$PROJECT" \
  --configuration Release \
  --runtime linux-bionic-arm64 \
  --self-contained true \
  --output "$OUT_DIR" \
  -p:PublishAot=true \
  -p:PublishAotUsingRuntimePack=true \
  -p:DisableUnsupportedError=true \
  -p:PublishReadyToRun=false \
  -p:StripSymbols=true

BINARY="$OUT_DIR/NoaChess.UCI"
if [[ ! -f "$BINARY" ]]; then
  echo "error: NativeAOT publish completed but expected executable is missing: $BINARY" >&2
  echo "publish directory contents:" >&2
  find "$OUT_DIR" -maxdepth 2 -type f -printf '%P\n' >&2
  exit 1
fi

chmod 755 "$BINARY"
file "$BINARY"

READELF="$TOOLCHAIN_BIN/llvm-readelf"
if [[ ! -x "$READELF" ]]; then
  READELF="$(command -v readelf || true)"
fi
if [[ -z "$READELF" ]]; then
  echo "error: llvm-readelf/readelf is required to verify the output architecture." >&2
  exit 1
fi

# Capture the complete header before matching it. With `set -o pipefail`,
# piping readelf directly to `grep -q` can report a false failure: grep exits
# as soon as it finds the match, and readelf may then receive SIGPIPE.
ELF_HEADER="$("$READELF" -h "$BINARY")"
if ! grep -Eq 'Machine:[[:space:]]*AArch64' <<<"$ELF_HEADER"; then
  echo "error: output is not an AArch64 ELF executable." >&2
  printf '%s\\n' "$ELF_HEADER" >&2
  exit 1
fi

# Android NativeAOT commonly emits a position-independent executable (ET_DYN).
# Accept both ET_DYN (PIE) and ET_EXEC while rejecting shared objects/other ELF
# types that are not executable images.
if ! grep -Eq 'Type:[[:space:]]*(DYN|EXEC)([[:space:]]|$)' <<<"$ELF_HEADER"; then
  echo "error: output is not an executable ELF image (expected DYN/PIE or EXEC)." >&2
  printf '%s\\n' "$ELF_HEADER" >&2
  exit 1
fi

echo "NativeAOT Android Bionic ARM64 executable verified: $BINARY"
if [[ ! -f "$ROOT/src/NoaChess.UCI/Resources/noa-embedded.noannue" ]]; then
  echo "note: no noa-embedded.noannue was present in the source archive; the engine uses its classical-evaluation fallback unless an NNUE model is supplied separately."
fi
