#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NDK="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
if [[ -z "${NDK}" || ! -f "${NDK}/build/cmake/android.toolchain.cmake" ]]; then
  echo "ERROR: Set ANDROID_NDK_HOME (or ANDROID_NDK_ROOT) to an installed Android NDK." >&2
  exit 1
fi

API=24
ABI=arm64-v8a
OUT="${ROOT}/build-android"
TOOLCHAIN="${NDK}/build/cmake/android.toolchain.cmake"
LLVM_BIN="${NDK}/toolchains/llvm/prebuilt/linux-x86_64/bin"

build_one() {
  local name="$1" dotprod="$2"
  local dir="${OUT}/${name}"
  cmake -S "${ROOT}" -B "${dir}" \
    -DCMAKE_TOOLCHAIN_FILE="${TOOLCHAIN}" \
    -DANDROID_ABI="${ABI}" \
    -DANDROID_PLATFORM="android-${API}" \
    -DANDROID_STL=c++_static \
    -DCMAKE_BUILD_TYPE=Release \
    -DNOA_DOTPROD="${dotprod}" \
    -DNOA_BUILD_TESTS=OFF
  cmake --build "${dir}" --config Release --parallel
  install -D "${dir}/noachess" "${OUT}/artifacts/noachess-${name}"
}

build_one arm64-neon OFF
build_one arm64-dotprod ON

NEON_BIN="${OUT}/artifacts/noachess-arm64-neon"
DOTPROD_BIN="${OUT}/artifacts/noachess-arm64-dotprod"
file "${NEON_BIN}" "${DOTPROD_BIN}"
"${LLVM_BIN}/llvm-readelf" -h "${NEON_BIN}" | grep -q 'AArch64'
"${LLVM_BIN}/llvm-readelf" -h "${DOTPROD_BIN}" | grep -q 'AArch64'
"${LLVM_BIN}/llvm-objdump" -d "${NEON_BIN}" > "${OUT}/neon-disassembly.txt"
"${LLVM_BIN}/llvm-objdump" -d "${DOTPROD_BIN}" > "${OUT}/dotprod-disassembly.txt"
if ! grep -Eiq '\b(smull|saddlp|addv)\b' "${OUT}/neon-disassembly.txt"; then
  echo "ERROR: NEON build contains no expected Advanced SIMD arithmetic." >&2
  exit 1
fi
if ! grep -Eiq '\b(sdot|udot)\b' "${OUT}/dotprod-disassembly.txt"; then
  echo "ERROR: DotProd build contains no SDOT/UDOT instruction." >&2
  exit 1
fi

echo "Both Android ARM64 engine binaries are in ${OUT}/artifacts/"
