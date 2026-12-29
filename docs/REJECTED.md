# Tried and rejected

Ideas that looked promising and lost, so they need not be tried again unchanged. Most were
measured in Lune 0.10.4, whose [older Luau can reverse a native result](FINDINGS.md#check-which-luau-your-lune-embeds).
Munire's used standalone Luau 0.748. Try a native one again on a current compiler before treating
it as settled.

Each library's own document has the rest and the exact figures.

| Idea | Result | Source |
|---|---|---|
| Wrap Fenwick tree indexes with `bit32.bor(…, 0)` | Slower in both modes, here too on 0.748 | [Volvere](https://github.com/struere/volvere/blob/main/docs/DESIGN.md) |
| Generic loops in `filter`, `map` and `flatten` | 2.8–9.5% faster interpreted, 10–35% slower native | [Servare](https://github.com/struere/servare/blob/main/docs/DESIGN.md) |
| Binary-search 11 curve samples in a loop | 16–26% slower native | [Movere](https://github.com/struere/movere/blob/main/docs/DESIGN.md) |
| Hold spring fields in locals while stepping | Tie | [Movere](https://github.com/struere/movere/blob/main/docs/DESIGN.md) |
| Copy tracking state into locals, split off the miss path | Tie in both modes | [Fluere](https://github.com/struere/fluere/blob/main/docs/DESIGN.md) |
| One shared write function for three setters | `Set` 22% slower interpreted, 15% native | [Fluere](https://github.com/struere/fluere/blob/main/docs/DESIGN.md) |
| Return messages from a hot helper to raise them outside | 6–10% slower native | [Purgare](https://github.com/struere/purgare/blob/main/docs/DESIGN.md) |
| Track visited tables while merging a patch | 0.85 times native. A shallow clone avoided the need | [Condere](https://github.com/struere/condere/blob/main/docs/DESIGN.md) |
| A Lua array as the hex lookup | Same speed as a `buffer`, 60–100% longer load | [Tingere](https://github.com/struere/tingere/blob/main/docs/DESIGN.md) |
| Alias and canonical name tables | More native code and heap than compact strings | [Premere](https://github.com/struere/premere/blob/main/docs/DESIGN.md) |
| `xpcall(coroutine.yield())` without a wrapper | 34% slower interpreted, 7% native | [Nuntiare](https://github.com/struere/nuntiare/blob/main/docs/DESIGN.md) |
| More fields on the signal, for counters and caches | Two workloads 18–62% slower | [Nuntiare](https://github.com/struere/nuntiare/blob/main/docs/DESIGN.md) |
| Merge deferred fires of several signals into one | Changes the order that `BindableEvent` guarantees | [Nuntiare](https://github.com/struere/nuntiare/blob/main/docs/DESIGN.md) |
| Decode Base64 from packed `readu32` words | 5–7% faster native, 10–16% slower interpreted | [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS13.md) |
| Unrolled SHA-256 copies for HKDF | More spills, 124 KiB more heap, slower than the shared one | [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS12.md) |
| Hash two BLAKE3 chunks in lockstep | Slower native: x64 has too few registers | [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS12.md) |
| A fast path for exactly the benchmark's input size | Special-cases the benchmark | [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS11.md) |
