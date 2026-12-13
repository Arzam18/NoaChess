# NoaChess — native C++ port baseline

This folder contains a **flat, standalone C++20 UCI engine build** based on the supplied NoaChess 6.7.10 source snapshot. The original C# project remains unchanged beside this folder. All native engine files, tests, CMake configuration and build scripts live directly in `noachess/`; there are no nested source/include/test directories.

## Important port status

This is a working native baseline, **not yet a strength-equivalent or feature-complete translation of the C# engine**. The supplied project is a large, actively tuned .NET 10 engine. The native implementation brings up the independent chess core and a native search path, but it does not claim exact node-count parity or Elo parity with the original.

### Implemented in this native baseline

- C++20, standalone UCI executable; no Java, C#, .NET or shared runtime dependency.
- 64-square board state with per-color/per-piece bitboards and a mailbox array.
- FEN import/export, UCI move parsing, legal move generation, promotions, castling and en passant.
- Make/unmake state restoration, Zobrist hashing, repetition and 50-move handling, plus basic dead-position detection.
- Iterative deepening, aspiration windows, negamax alpha-beta, PVS, quiescence, transposition table, null-move pruning, late-move reductions, futility/SEE pruning and killer/history ordering.
- A native tapered classical evaluation with material, piece-square terms, mobility, pawn structure, bishop pair, rook-file activity, king shelter and outpost terms.
- ARM NEON and ARMv8.2-A DotProd evaluation kernels. The DotProd build uses `SDOT` for the compact 16-feature classical-evaluation lane; this is **not** the original NoaChess NNUE.
- UCI commands: `uci`, `isready`, `ucinewgame`, `setoption`, `position`, `go`, `stop`, `quit`; diagnostic `d`, `eval` and `perft` commands are also available.

### Not yet ported from the complete C# engine

- The exact NoaChess classical evaluator, including all source-side tuning and caching paths.
- The original NNUE inference pipeline, its incremental accumulator/cache implementation, and its full model-format compatibility.
- The `wide512s1` NNUE network. The uploaded source archive **does not contain** `src/NoaChess.UCI/Resources/noa-embedded.noannue`; the upstream project makes that resource optional and falls back to classical evaluation when it is absent. `UseNNUE` therefore remains off in this native baseline.
- Full Lazy SMP worker pool (native build currently supports one search thread), complete NoaChess time-management behavior, and all 159 source UCI options.
- Syzygy probing/root DTZ ranking, WPF GUI, PGN/SAN application layer, diagnostics/profilers and the full original xUnit suites.

The native UCI option `Threads` is intentionally limited to 1. `UseNNUE` is off by default. Setting it true prints an informational message and keeps classical evaluation active. `EvalFile` is currently recorded but not evaluated. `SyzygyPath` is accepted for protocol compatibility but tablebase probing is not implemented in this baseline.

## Host build and tests

Requires CMake 3.20+ and a C++20 compiler.

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DNOA_BUILD_TESTS=ON
cmake --build build --parallel
ctest --test-dir build --output-on-failure
```

The native tests validate the start position, NoaChess's own Kiwipete/position-3/position-4 Perft fixtures, special-move make/unmake and hash restoration, en-passant hash identity and a legal search result. Assertions are explicitly enabled for the test target even in Release builds.

Run as a UCI engine:

```bash
./build/noachess
```

Example protocol:

```text
uci
isready
position startpos
go depth 12
stop
quit
```

## Android ARM64 build

The included `build-android.sh` builds two engine-only binaries using Android NDK r27c `27.2.12479018`, API 24, `arm64-v8a`, and the static C++ runtime:

```bash
export ANDROID_NDK_HOME=/path/to/android-ndk-r27c
bash build-android.sh
```

Output:

- `build-android/artifacts/noachess-arm64-neon` — ARM64 NEON baseline (`-march=armv8-a+simd`).
- `build-android/artifacts/noachess-arm64-dotprod` — ARMv8.2-A DotProd (`-march=armv8.2-a+dotprod`, `-mtune=cortex-a76`).

The script checks that both files are AArch64 executables, that the NEON build contains Advanced SIMD instructions, and that the DotProd build contains `SDOT`/`UDOT`. The matching GitHub Actions workflow is at `.github/workflows/build-noachess-android.yml`.

The Android NDK is not installed in the current authoring environment, so Android cross-build verification must be completed by the supplied GitHub Actions workflow. Host compilation and native correctness tests have been run successfully.

## Attribution and license

NoaChess source snapshot: version 6.7.10, MIT License, copyright Juan Carlos Jimenez Vadillo (2026). The upstream license text is included as `LICENSE.txt`. This native port is a separate implementation based on the source architecture and preserves that attribution.
