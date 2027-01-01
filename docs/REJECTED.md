# Tried and rejected

Ideas that looked promising and lost, so they need not be tried again unchanged. Most were
measured in Lune 0.10.4, whose [older Luau can reverse a native result](FINDINGS.md#check-which-luau-your-lune-embeds).
Munire's used standalone Luau 0.748, except its Pass 15 and 16 rows, which used 0.751. Those marked ✓
lost again, or tied, on Luau 0.751. Those marked M1 were measured in Lune 0.11.2 on an Apple M1.

Each library's own document has the rest and the exact figures.

| Idea | Result | Source |
|---|---|---|
| ✓ Wrap Fenwick tree indexes with `bit32.bor(…, 0)` | 16–22% slower in both modes | [Volvere](https://github.com/struere/volvere/blob/main/docs/DESIGN.md) |
| ✓ Generic loops in `filter`, `map` and `flatten` | 2.8–9.5% faster interpreted, 10–35% slower native | [Servare](https://github.com/struere/servare/blob/main/docs/DESIGN.md) |
| ✓ Binary-search 11 curve samples in a loop | 16–26% slower native | [Movere](https://github.com/struere/movere/blob/main/docs/DESIGN.md) |
| Hold spring fields in locals while stepping | Tie | [Movere](https://github.com/struere/movere/blob/main/docs/DESIGN.md) |
| ✓ Copy tracking state into locals, split off the miss path | Tie in both modes | [Fluere](https://github.com/struere/fluere/blob/main/docs/DESIGN.md) |
| One shared write function for three setters | `Set` 22% slower interpreted, 15% native | [Fluere](https://github.com/struere/fluere/blob/main/docs/DESIGN.md) |
| Return messages from a hot helper to raise them outside | 6–10% slower native | [Purgare](https://github.com/struere/purgare/blob/main/docs/DESIGN.md) |
| Track visited tables while merging a patch | 0.85 times native. A shallow clone avoided the need | [Condere](https://github.com/struere/condere/blob/main/docs/DESIGN.md) |
| ✓ A Lua array as the hex lookup | Same speed as a `buffer`, 60–100% longer load | [Tingere](https://github.com/struere/tingere/blob/main/docs/DESIGN.md) |
| Alias and canonical name tables | More native code and heap than compact strings | [Premere](https://github.com/struere/premere/blob/main/docs/DESIGN.md) |
| `xpcall(coroutine.yield())` without a wrapper | 34% slower interpreted, 7% native | [Nuntiare](https://github.com/struere/nuntiare/blob/main/docs/DESIGN.md) |
| More fields on the signal, for counters and caches | Two workloads 18–62% slower | [Nuntiare](https://github.com/struere/nuntiare/blob/main/docs/DESIGN.md) |
| Merge deferred fires of several signals into one | Changes the order that `BindableEvent` guarantees | [Nuntiare](https://github.com/struere/nuntiare/blob/main/docs/DESIGN.md) |
| Decode Base64 from packed `readu32` words | 5–7% faster native, 10–16% slower interpreted | [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS13.md) |
| Unrolled SHA-256 copies for HKDF | More spills, 124 KiB more heap, slower than the shared one | [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS12.md) |
| Hash two BLAKE3 chunks in lockstep | Slower native: x64 has too few registers | [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS12.md) |
| A fast path for exactly the benchmark's input size | Special-cases the benchmark | [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS11.md) |
| ✓ `vector` lanes for small-integer arithmetic, native | No faster than scalar code; ML-KEM's transforms about 12 times slower | [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS15.md) |
| ✓ Unroll Keccak by 4 or 6 rounds, or fuse its steps further | 0.61–0.96 times; some past the [size limit](FINDINGS.md#a-function-that-is-too-large-runs-interpreted-without-a-warning) | [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS15.md) |
| ✓ An integer write offset in a byte parser | 20–25% faster native, 23–30% slower interpreted | [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS15.md) |
| ✓ A lookup table that starts at key 0 | Key 0 is in the hash part, so zero bytes were slower than the rest and the speed depended on the data | [Munire](https://github.com/struere/munire/blob/main/docs/DESIGN.md) |
| ✓ Plain `+` in a native ChaCha20 kernel | 4 times slower: the sums stay in floating point | [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS16.md) |
| ✓ Loop-carried locals and one loop body with a branch, native | 0.88–0.96 times, and 0.70 from spills | [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS16.md) |
| ✓ Seven specialized BLAKE3 compression functions | Closed a 5% gap for 274 KiB of heap and 9% more import time | [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS16.md) |
| M1: Reorder constructors so that states and computeds share field slots | 5% faster native on one workload, 2% on another, ties on the rest | [Fluere](https://github.com/struere/fluere/blob/main/docs/DESIGN.md) |
| M1: `number` annotations on locals that Movere reads from fields | At most 2% faster native in the library, otherwise ties | Recorded here only |
| M1: `Delay` through the pooled runner that `Defer` uses | Saves a closure, yet 5% slower native and a tie interpreted | [Purgare](https://github.com/struere/purgare/blob/main/CHANGELOG.md) |
| M1: Pack the arguments of `Array.zip` once | 0.87–0.92 times on two short arrays | [Servare](https://github.com/struere/servare/blob/main/docs/DESIGN.md) |
| M1: Put optional fields in a struct's prefilled template | Clearing the absent ones costs more than the clone saves | [Condere](https://github.com/struere/condere/blob/main/docs/DESIGN.md) |
| M1: Read all fields into locals before writing them to a `buffer` | Tie native, up to 4% slower interpreted | Recorded here only |
