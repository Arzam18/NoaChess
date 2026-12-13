# NoaChess Android ARM64 NativeAOT build

NoaChess is a C#/.NET 10 engine. This build publishes the existing
`src/NoaChess.UCI/NoaChess.UCI.csproj` and its Core/Engine project references;
it does not translate or replace the chess engine with C/C++.

## Build with GitHub Actions

1. Upload the files from this change to the repository, preserving their paths.
2. Open **Actions → Build NoaChess Android NativeAOT → Run workflow**.
3. Download the `NoaChess-Android-ARM64-NativeAOT` artifact from the completed run.

The artifact contains the single `NoaChess.UCI` ELF executable. The workflow
runs the Core and Engine test projects before publishing. The publish script
uses .NET 10, Android NDK r27c (`27.2.12479018`), API level 24, and the
`linux-bionic-arm64` NativeAOT runtime identifier.

## Why `linux-bionic-arm64`

This is a standalone UCI command-line executable, not an Android APK. The
.NET NativeAOT Android Bionic guidance uses `linux-bionic-arm64` for command-line
executables. The `android-arm64` runtime identifier is intended for Android app
packaging and is not the target used by this script.

## Run from Termux

Android shared storage is not an executable location. In Termux, copy the
binary into Termux's private home directory, then make it executable:

```sh
mkdir -p ~/bin
cp /sdcard/Download/NoaChess.UCI ~/bin/noachess
chmod 700 ~/bin/noachess
~/bin/noachess
```

For a basic UCI check, send `uci`, `isready`, and `quit` on standard input.

## CPU and evaluation notes

The output targets generic AArch64. AArch64 includes the Advanced SIMD
(NEON) baseline, but this build does not force the optional ARMv8.2 DotProd
extension. That keeps the executable suitable for ARM64 devices that do not
implement DotProd. The source has x86-specific AVX2/SSE paths with managed
fallback paths; this NativeAOT build does not turn those x86 intrinsics into
ARM dot-product instructions automatically.

The uploaded source archive does not contain
`src/NoaChess.UCI/Resources/noa-embedded.noannue` (that file is ignored by the
repository). Consequently, this build does not embed the `wide512s1` NNUE
network and will use the engine's classical evaluator unless an NNUE model is
provided separately. The .NET Android Bionic guidance also notes that Android
does not ship the standard OpenSSL libraries; NNUE model loading uses SHA-256,
so a compatible OpenSSL library may need to be supplied when enabling external
or embedded NNUE loading.

This workflow can verify that the output is an AArch64 ELF executable, but it
cannot execute the Android Bionic binary on the Ubuntu x64 runner. Final UCI
startup and search validation must be done on an Android device or in Termux.
