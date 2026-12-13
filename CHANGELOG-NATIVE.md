# Native port changelog

## Native baseline 0.1 — NoaChess 6.7.10 source snapshot

- Added a flat `noachess/` directory containing all C++20 native source, headers, tests and build files.
- Preserved the original C# source tree and project files unchanged.
- Implemented a standalone UCI host, chess position core, legal move generation, FEN handling, make/unmake, Zobrist hashing, perft, classical evaluation and single-threaded alpha-beta search.
- Added ARM64 NEON and ARMv8.2-A DotProd build variants; the DotProd path uses an explicit `vdotq_s32` intrinsic and is checked for `SDOT`/`UDOT` in the Android build script.
- Added host-side regression tests using the original repository's Perft fixtures.

### Known gaps

The original NNUE system and network file, exact classical evaluation parity, Lazy SMP, full tuned search, Syzygy, full time-manager, full UCI option set and WPF application are not in this baseline. See `README.md` before using it in strength comparisons.
