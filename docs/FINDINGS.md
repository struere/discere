# Findings

What the [Struere](https://github.com/struere) libraries learned about writing fast, correct
Luau for Roblox. Each entry gives a rule, the evidence, and where it stands:

- **Checked**: a script in [checks](../checks) reproduces it on standalone Luau 0.751 and
  on Lune 0.11.2, which embeds 0.748.
- **Timed**: the current figures are in [MEASUREMENTS.md](MEASUREMENTS.md) for x64 and
  [MEASUREMENTS-ARM64.md](MEASUREMENTS-ARM64.md) for an Apple M1. **Timed on x64** means the case
  has not been run on ARM64 yet.
- **Source**: read in the source of Luau 0.751, in the file named.
- **Recorded**: measured once, in the library named. Measure again before relying on it.

None of the timings come from Roblox. Its clients interpret Luau and only servers run native
code, so read both columns. What was tried and did not help is in [REJECTED.md](REJECTED.md).

A figure such as "1.5 times" is how many times as fast the change made the code. The timed cases do
little besides the change, so expect much less in a real library: the entries give both where
both are known.

## Engines and measuring

### Check which Luau your Lune embeds

`print(_VERSION)` shows it after the `+`. Lune 0.10.4 embeds Luau 0.694, and an old compiler can
reverse a result: there, [wrapping every
addition](#in-native-code-wrap-every-addition-of-straight-line-integer-code) gained nothing and made
Munire's SHA-256 0.8 times as fast, where 0.748 and 0.751 make both 2.6 times as fast. On x64, Lune
0.11.2, which embeds 0.748, agrees with standalone 0.751 on the direction of every timed case but
[`i % 8`](#prefer-operators-and-builtins-that-have-a-fast-path), interpreted.
On ARM64 one case reverses: [`string.char`](#pick-byte-tricks-by-mode), native. Sizes can still
differ, mostly interpreted. Repeat native measurements taken in Lune 0.10.4.

**Timed** on 0.11.2. The figures for 0.10.4 are recorded here only.

### Giving a chunk an environment turns native code off

`luau.load(source, { environment = env, codegenEnabled = true })` runs interpreted and without
fast calls, and says nothing. It took longer than plain interpreted code. The specs and
benchmarks of 11 libraries were labelled native and were not. Pass globals in as parameters
of a wrapping function instead, as [Loader.luau](../shared/tests/Harness/Loader.luau) does.

**Checked** by [lune.luau](../checks/lune.luau), and in each library by
[native_loader.spec.luau](../shared/tools/tests/native_loader.spec.luau).

### A function that is too large runs interpreted, without a warning

In a module marked `--!native`, a straight-line loop body of 1,600 simple statements compiled and
one of 2,000 did not, on Luau 0.694, 0.740 and 0.748 (x64). Results stay correct and the speed drops
by 7 to 17 times on x64, and 3.6 times on an Apple M1. All 80 rounds of SHA-512 in one function hit
this. Time each large hot function both ways in the release gate, and require a ratio well under the
measured one.

**Checked** by [oversized.luau](../checks/oversized.luau).

### The standalone Luau turns on unfinished features

The `luau` program enables every flag whose name starts with `Luau`, including features that are
still being worked on. Roblox and Lune choose their own. `luau --fflags=false` turns them off. Of the
first 16 timed cases only one moved, `bit32.rshift` against `step *= 0.5`, from 1.43 to 1.60
native, but compare both before trusting a result that only the standalone program shows.

**Source**: `CLI/src/Flags.cpp`. The comparison is recorded here only.

### Measure on more than one kind of processor

x64 and ARM64 disagree on whether some changes help at all:

| Change, native | Core i7-12700F, x64 | Apple M1, ARM64 |
|---|---:|---:|
| Generic loop that calls a function | 0.86 | tie |
| `string.char` and `writestring`, standalone Luau | 0.86 | 1.31 |
| Munire's CRC-32 with [multiplied offsets](#shift-and-mask-buffer-offsets) and a split `bxor` | 0.52 | 1.15 |

Phones and tablets are ARM64, and clients there interpret. Take a change that wins on one and ties
on the other, and leave one that loses on either.

**Timed**.

### Compare in pairs, in several processes

- Run both versions in one process, warmed up, in alternating order. Check that they return
  the same result. Take the median, and repeat in at least three processes.
- Treat a difference within 3%, or within the spread between processes, as a tie.
- Pin the run to performance cores with [pinned.ps1](../shared/benchmarks/pinned.ps1).
- Report the mean and P99 as well when the code allocates. A median hides garbage collection
  that falls on a few frames. Celer's measurements showed medians and means ranking
  libraries differently.
- Confirm a small win in the whole library. One string per small item won alone and lost in
  Celer's real frame, because of garbage collection.
- Label results with the version that ran, not the version being released.
- Read the bytecode of a new timed case with `luau-compile --text`. The compiler works out constant
  expressions, vectors included, so one side of a pair can end up doing nothing.

**Recorded** in [Celer](https://github.com/struere/celer/blob/main/docs/DESIGN.md).

### Time key setup separately and profile both execution modes

In Munire's interpreted ML-KEM exchange, about six sevenths of the time went to the
Keccak permutation. Profile the shared hash before tuning polynomial loops. For ML-KEM-768,
Munire and rbx-cryptography 6.1.0 tied interpreted (7.50 and 7.71 ms), while the reference
led natively (154 against 206 µs). A native speedup need not carry over to clients.

State whether the timed call rebuilds the key. In the reference alone, retaining an
ML-DSA-65 verifier cut verification from 177 to 28 µs native and 9.46 to 1.05 ms
interpreted. For signing, use identical randomness to compare the same retry count,
then vary it separately to measure user-visible latency.

**Recorded** in [Munire](https://github.com/struere/munire/blob/main/benchmarks/README.md),
30 December 2026. Pinned Windows x64, standalone Luau 0.751 at `-O2`, medians of three
process medians. The benchmark files are `mlkem-differential.luau` and `mldsa-differential.luau`.

### Measure cold imports even when warm throughput holds

Across 24 existing SHA-2, SHA-3, SHAKE and HMAC cases, adding hash variants to shared
kernels left the geometric mean speed ratio at 1.000 native and 0.997 interpreted.
Across the whole update, including ML-KEM, ML-DSA and BLAKE2b, the full import grew
from 261 to 337 ms native and 86 to 110 ms interpreted. Retained heap rose from
1,696 to 2,097 KiB. Lite still loaded the same 11 modules and tied on load time,
but its shared modules cost another 9 KiB. Count retained bytes as well as dependencies.

Generated, unrolled kernels are where this bites. A first version of Munire's faster SHA-3
made it 1.05 to 1.09 times as fast native and cost 26% more import time and 611 KiB more
heap. Trimmed to the changes that carried the speed, it kept the gain for 0.2% to 0.5% more
load time and 27 KiB. Seven specialized BLAKE3 compression functions closed a 5% gap at
64 KiB for 274 KiB and 9% more import, and were left out. Set a budget for load time and
retained heap before the work starts, and measure both for each change.

**Recorded** in [Munire](https://github.com/struere/munire/blob/main/benchmarks/README.md),
30 December 2026. Pinned Windows x64, nine fresh launches per mode and import against
`087810e` using `benchmarks/startup.py`. The SHA-3 and BLAKE3 figures are from
[Pass 16](https://github.com/struere/munire/blob/main/benchmarks/PASS16.md), 1 January 2027.

### Lune's scheduler is not Roblox's

Lune replaces `coroutine.resume`. Resuming an idle coroutine takes about 0.33 µs in Lune 0.11.2 and
0.04 µs in standalone Luau, and Celer's whole hand-off took 0.9 µs against 0.14 µs. Code that starts
many threads looks slower in Lune than it is.

**Recorded** in [Celer](https://github.com/struere/celer/blob/main/docs/DESIGN.md).

## Performance: one library, two engines

### Give a hot loop a second kernel for the interpreter

The shapes that make native code fast are often slow interpreted, and the reverse. Where one
loop dominates, keep two kernels: the native one in a module marked `--!native`, and the
interpreter one in a module that is not, so that it takes none of Roblox's native code memory.
Munire's interpreter kernels:

- **Keccak** keeps its 50 state words in locals. One permutation took 23.1 µs against 38.0 µs
  for the `buffer` kernel interpreted, but 1.9 µs against 0.71 µs native, where 50 live words
  spill out of the registers. SHA-3 became about 1.5 times as fast interpreted.
- **Base64** reads 16 or 48 bytes per multi-return `string.byte` call and writes four
  characters per `writeu32`. Encoding became 1.31 to 1.50 times as fast and decoding 1.82 to
  2.56 times.
- **ChaCha20** [lets sums grow](#in-the-interpreter-let-sums-grow-and-wrap-once): 1.64 to 1.68
  times as fast.
- **Curve25519** keeps field elements in locals and in `vector`s, with [limbs below
  2^24](#use-vector-lanes-for-small-integers-only-interpreted). With a shorter comb, Ed25519
  signing became 1.62 times as fast and X25519 key generation 1.84 times.

Choose between them by timing a public input on first use, three times and interleaved, and
keep the native kernel on a tie. Roblox runs native code only on servers and Android clients,
and code past the native memory limit runs interpreted without warning, so no fixed choice
fits every device. Both kernels must give the same result for every input, so a wrong choice
costs only speed, and the specs have to run with each kernel forced. The second kernel costs
load time and heap, so [measure the import](#measure-cold-imports-even-when-warm-throughput-holds).

**Recorded** in [Munire](https://github.com/struere/munire/blob/main/docs/DESIGN.md),
Passes 15 and 16. Pinned Windows x64, standalone Luau 0.751 at `-O2`.

## Performance: objects and tables

### Keep method names out of a crowded hash slot

`object:Method()` first looks for `Method` among the object's own fields. Luau skips most of that
unless the key in the name's home slot is chained to another. That happens when two or more fields
have that home, or when the slot holds a field pushed out of its own home with another behind it. It
depends on the field names, their number and sometimes their order, never on their values, so
renaming a private field fixes it.

The timed case is 1.5 to 2.2 times as fast native and 1.1 to 1.3 times interpreted. In the libraries
(Lune 0.11.2, Apple M1 and Core i7-12700F):

| Call | M1, native | M1, interpreted | i7, native | i7, interpreted | Renamed |
|---|---:|---:|---:|---:|---|
| Purgare `IsCleaning` | 2.05 | 1.14 | 1.76 | 1.23 | `_len`, `_keys`, `_parentSlot` |
| Fluere `Set`, same value | 1.84 | 1.10 | 1.51 | 1.15 | `_subsLen`, `_equals` |
| Fluere `Set`, unobserved | 1.43 | 1.04 | 1.23 | 1.05 | the same |
| Volvere `GetCellRect` | 1.38 | 1.03 | 1.35 | 1.06 | `_gapX` |
| Purgare `Add` and `Detach` | 1.20 | 1.02 | 1.12 | 1.04 | as above |
| Nuntiare connect and disconnect | 1.10–1.16 | 1.01–1.02 | 1.06–1.14 | 1.06–1.11 | `_prev`, `_next` |

String hashes are the same in every run, so this can be worked out from the source.
[slots.luau](../tools/slots.luau) lists the methods affected, and the objects it could not read:

```sh
lune run tools/slots.luau ../fluere ../nuntiare
```

Run it again after adding, removing, renaming or reordering a field: a new name can clear one method
and slow another.

**Checked** (where fields land) by [facts.luau](../checks/facts.luau), and **timed**.
**Source**: `LOP_NAMECALL` in `VM/src/lvmexecute.cpp`.

### Give a field the same slot in every table read by one line

Each place in the code that reads `object.field` remembers one slot. If it sees two kinds of object
whose slots for the field disagree, it misses each time the kind changes. Listing shared fields first
often makes them agree but not always, so check with `Layout.slots` in
[layout.luau](../checks/layout.luau). Matching slots were 2.0 to 4.5 times as fast native and 1.1 to
1.3 interpreted.

It has to be the hot line of a program to show. In Fluere, reordering constructors
gained 5% native on one workload, 2% on another and nothing on the rest, so it was left alone.

**Timed**.

### Store `false`, not `nil`, in a field of an object with a class

Reading a field that is `nil` goes on to look in the metatable's `__index`, on every read. `false`
stops at the object: 3.6 to 7.8 times as fast native, and up to 2.2 interpreted.

**Timed**, and recorded in
[Nuntiare](https://github.com/struere/nuntiare/blob/main/docs/DESIGN.md).

### Copy inherited methods into the class

Each further `__index` is another lookup. Assigning `Child.Method = Parent.Method` once at load made
the call 1.8 to 3.1 times as fast native and 1.3 to 1.6 interpreted.

**Timed**.

### Build a table in one constructor, with every key

Assigning a key that the constructor lacks makes the table grow. Reserve it with `false`: about
twice as fast. A literal with constant keys is also faster than `table.clone` and assignment.
Keep hot objects at eight keys or fewer, since the ninth doubles the hash part. Nuntiare's
signal gained more by going from eight keys to seven, but the timed case shows at most 9%.

If the keys cannot all go in the constructor, start from `{}` rather than from some of them. For
`local t = {}` or `local t = setmetatable({}, mt)`, the compiler counts the field names assigned to `t`
later and reserves room for them. It does not for a constructor that already has a key, or for a
table that goes straight into a field: 1.3 to 1.6 times as fast.

**Timed**, and recorded in
[Nuntiare](https://github.com/struere/nuntiare/blob/main/docs/DESIGN.md). **Source**:
`Compiler/src/TableShape.cpp`.

### Clone a prefilled table when the keys are known only at run time

A schema or a config decides the keys once, then the same shape is built many times. Build one
frozen table with every key, `table.clone` it, and assign: 2.2 to 2.9 times as fast native and 1.8
to 2.3 interpreted, against filling `{}` in a loop. Condere's structs became 1.28 times as fast
native with 8 fields and 1.57 with 20, and 1.07 and 1.19 interpreted, on an Apple M1. A Core i7-12700F
gave 1.3 to 1.6 and 1.65 native, and 1.1 and 1.23 interpreted.

Two things to get right:

- A key that ends up absent must be set to `nil`, or the placeholder leaks into the result.
- Put only the keys that are always there in the template. Clearing optional ones costs more than
  the clone saves.

**Timed**, and recorded in
[Condere](https://github.com/struere/condere/blob/main/CHANGELOG.md).

### Use `table.create` for lists, and `{}` for dictionaries

`table.create(n)` reserves the array part only. It makes a list 1.3 to 1.9 times as fast to fill,
and does nothing for string or object keys, where it wastes memory and is 6% to 12% slower than
`{}`.

**Timed**.

### Append with `table.insert`

On ARM64 `table.insert(list, value)` is 1.2 to 1.5 times as fast as `list[#list + 1] = value`, which
has to find the length first. On x64 it is so only interpreted in Lune, at 1.25 times, and otherwise a
tie. Where the code already keeps a count, `count += 1; list[count] = value` is faster again, by 1.05 to
1.25 times, and up to 1.5 native on x64. Do not add a count for this alone.

**Timed**.

### Join strings with `table.concat`

`text ..= piece` in a loop copies everything so far on each pass. Collecting the pieces and joining
them once was 1.7 to 3.6 times as fast for 16 short pieces.

**Timed**.

## Performance: functions

### Know what gets inlined

At `-O2` Luau inlines a call to a local function of the same file that is never reassigned. It does
not inline `:` calls, fields of a module table, functions with `...`, large functions, a function's
calls to itself, or a call whose several results are all passed on. The same small body was 3 to 6 times
as fast as a local function than as a field of a module. So keep small hot helpers local to the file
that uses them.

**Timed**. **Source**: `Compiler/src/Compiler.cpp`.

### Pass arguments to `pcall` instead of making a closure

`pcall(f, x)` creates nothing, where `pcall(function() return f(x) end)` creates a function on every
call. It is 1.3 to 1.6 times as fast. To read a field that might raise, write one local function that returns
`object[name]` and call `pcall(read, object, name)`. Fluere's scopes full of connections became 1.2
times as fast in both modes.

**Timed**, and recorded in
[Fluere](https://github.com/struere/fluere/blob/main/CHANGELOG.md).

### Let closures capture variables that never change

A captured local that is assigned anywhere after its declaration needs an extra object to share it,
and every read goes through that. Copy it to a new local once it is final, and capture the copy: 1.5
to 2.0 times as fast. A closure that captures nothing, or only top-level locals that never change and
are declared outside any loop, is made once and reused.

**Timed**. **Source**: `Compiler/src/Compiler.cpp`.

### Put parentheses around a single result of `select`

`return select(i, ...)` returns everything from `i` on. `return (select(i, ...))` returns one value,
and Luau has a fast path for it: 1.4 to 2.5 times as fast. `local value = select(i, ...)` takes that
path too, so walking four arguments with it is 1.3 to 3.3 times as fast as packing them in a
table. Interpreted the two are level from about 16 arguments on. Native, `select` was still ahead
at 250.

**Timed**. The figures for 16 and 250 arguments are recorded here only.

### Annotate `vector` parameters, and nothing else for speed

Native code trusts a `vector` annotation enough to compile the arithmetic directly: 2.2 to 3.6 times
as fast. `number` annotations were ties, since Luau already guesses numbers, and gained Movere at
most 2%. Neither changed interpreted speed.

**Timed**.

## Performance: numbers, loops and bytes

### In native code, wrap every addition of straight-line integer code

`bit32.bor(a + b, 0)` keeps a 32-bit sum in an integer register, where a plain `+` goes through
floating point. In long unrolled code, wrap each addition and not only the final sum. That
was 2.6 times as fast in the timed case, in Munire's SHA-256, and 2.8 times in its BLAKE3.
Interpreted it is 5% to 18% slower. Write the two-argument form: `bit32.bor(a + b)` is the same
native on 0.748, but 1.3 times slower interpreted.

It gains nothing in a short loop, where one round is one pass.

**Timed**, and recorded in [Munire](https://github.com/struere/munire/blob/main/docs/DESIGN.md).

### In the interpreter, let sums grow and wrap once

Interpreted, a `bit32` or `buffer` call took 7 to 9 ns, and adding or multiplying two numbers
about 1.8 ns. Native, a `bit32` call took about 0.26 ns. So the interpreter wants the opposite of
[wrapping every addition](#in-native-code-wrap-every-addition-of-straight-line-integer-code). A
double holds every integer below 2^53 exactly, so add without wrapping and let the operation that
needs 32 bits take them: `bit32.bxor` and `buffer.writeu32` keep the low 32 bits of a
larger integer. Prove the largest sum stays under 2^53. Munire's interpreted ChaCha20 bounds every
sum by 42 × (2^32 − 1), checked by the script that generates it.

Native code must not do this: the same kernel with plain additions was 4 times slower
native, because the sums stay in floating point.

**Recorded** in [Munire](https://github.com/struere/munire/blob/main/docs/DESIGN.md),
30 December 2026 and [Pass 16](https://github.com/struere/munire/blob/main/benchmarks/PASS16.md).
Pinned Windows x64, standalone Luau 0.751 at `-O2`.

### Use `vector` lanes for small integers only interpreted

Interpreted, adding or multiplying two `vector`s costs about as much as the same operation on two
numbers, and does three float32 operations. float32 is exact for integers below 2^24, so three
limbs of up to 22 bits can be handled at once. Munire's interpreted curve code scans its
precomputed tables in constant time this way: each coordinate is four `vector`s of three 21- or
22-bit limbs, multiplied by 0, 1 or −1 and summed. Keep every lane under 2^24 at every step, and
prove it in the generator. Native, it does not pay: three-lane vectors
made ML-KEM's transforms 1.35 times as fast interpreted and about 12 times slower native, and
no faster than scalar code native in other kernels.

**Recorded** in [Munire](https://github.com/struere/munire/blob/main/docs/DESIGN.md),
30 December 2026 to 1 January 2027.

### Leave table indexes as plain numbers

The same trick on an index makes it slower in both modes, because tables are indexed with
doubles. When halving a step used as an index, `step *= 0.5` is faster than
`bit32.rshift(step, 1)`.

**Timed**, and recorded in [Volvere](https://github.com/struere/volvere/blob/main/docs/DESIGN.md).

### Never call a builtin through `any`

`(buffer :: any).readu8(b, i)` hides the global from the compiler, so it makes a full call
in place of a fast one: 2 times slower interpreted and 7 times slower native. Fix the type error
another way. A local set once from `buffer.readu8` is fine.

**Timed**, and recorded in [Celer](https://github.com/struere/celer/blob/main/docs/DESIGN.md).

### Avoid `...` on a hot path

Fixed parameters were 1.4 times as fast interpreted and 1.8 times native in a thin wrapper.
In Nuntiare's worker, which does more per call, the difference was about 10% native.

**Timed**, and recorded in [Nuntiare](https://github.com/struere/nuntiare/blob/main/docs/DESIGN.md).

### Choose the loop form by its body

`for i, value in list` is faster with a cheap body in both modes. When the body calls a function, a
numeric loop is faster native on x64 and level on ARM64. Interpreted, the generic loop is about 1.05
times as fast on x64 and 1.15 on ARM64.

**Timed**, and recorded in [Servare](https://github.com/struere/servare/blob/main/docs/DESIGN.md).

### Copy a table to a local before a loop that indexes it

It saves reading the upvalue on every pass. It matters only in tight loops: AES gained 10%,
while Movere and Fluere measured ties. On ARM64 the timed case is a tie too, except interpreted in
Lune, at 1.58 times.

**Timed**, and recorded in [Munire](https://github.com/struere/munire/blob/main/docs/DESIGN.md).

### Pick byte tricks by mode

`string.char(table.unpack(...))` with one `buffer.writestring` is 3 times as fast as a `writeu8`
loop interpreted, and slower native, except in standalone Luau on ARM64. Unpack at most 4,096 values
at a time. A `buffer` lookup table is faster than an array native. Interpreted it is as fast, except
in standalone Luau on ARM64, where it is 0.57 times.

**Timed**, and recorded in [Celer](https://github.com/struere/celer/blob/main/docs/DESIGN.md)
and [Tingere](https://github.com/struere/tingere/blob/main/docs/DESIGN.md).

### Prefer operators and builtins that have a fast path

- `x ^ 2` is 1.7 to 2.6 times as fast as `math.pow(x, 2)`, and 1.4 interpreted in Lune.
- `vector.dot(a, b)` is 1.4 to 1.9 times as fast interpreted as adding three products, and a tie native.
- `math.clamp` is up to 1.2 times as fast as `math.min` and `math.max` together.
- `math.max(a, b)` is up to 1.7 times as fast as an `if` interpreted. Native, it is up to 5% slower on
  ARM64 and 6% faster on x64.

Two operators do not help everywhere, so write the clearer form:

- `i % 8` against `bit32.band(i, 7)` is 1.1 to 1.2 times as fast interpreted on ARM64. On x64 it is
  0.75 times in standalone Luau and 1.04 in Lune. Native they are within 4%.
- `x // 1` and `math.floor(x)` are level on ARM64. On x64 `x // 1` is 0.75 times as fast interpreted in
  standalone Luau and 0.94 in Lune, and a tie native.

**Timed**.

### Shift and mask `buffer` offsets

A `buffer` offset has to be an integer. `bit32.extract(word, 8, 8) * 4` and `… + base` go through
floating point and back, where `bit32.band(bit32.rshift(word, 6), 0x3FC)` gives the same offset and
stays an integer: 1.64 times as fast native on x64, and 5% to 8% slower interpreted. It counts most when
each read chooses the next offset, as in a checksum, since every step waits for the conversion.

Multiplied offsets made Munire's CRC-32 0.52 times as fast native on x64, though it had gained on an
Apple M1. Shifting them, with one `buffer` for each lookup table in place of a base to add, is 1.5 times
as fast as before both changes native and 1.17 interpreted. This is the opposite of [table
indexes](#leave-table-indexes-as-plain-numbers), which are doubles.

**Timed on x64**, and recorded in
[Munire](https://github.com/struere/munire/blob/main/CHANGELOG.md).

### Watch registers before operations in native code

Values that do not fit in registers spill to memory. AES kept four state words, round keys and
table bases live and spilled 157 values. Writing the state to a scratch buffer and reading single
bytes back spilled none, and AES-GCM became 1.16 to 1.34 times as fast. On its own, reading
bytes in place of shifting a word was a tie. Unrolling stops helping once the variables no longer
fit. `luau-compile` reports spills and skipped functions.

**Timed** (the byte reads alone), and recorded in
[Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS12.md).

### Copy a small body rather than share it on the hottest path

One write function shared by Fluere's `Set`, `Update` and setter made `Set` 22% slower
interpreted and 15% native. A wrapper around Nuntiare's deferred fire doubled the cost of an
empty signal. Share by default, and copy only where a measurement shows the call.

**Recorded** in [Fluere](https://github.com/struere/fluere/blob/main/docs/DESIGN.md) and
[Nuntiare](https://github.com/struere/nuntiare/blob/main/docs/DESIGN.md).

### Convert strings to buffers once, at the edge

At 64 KiB, `buffer.tostring` took about 14 µs and `buffer.fromstring` about 8 µs. No Luau code
around them can win that back, so an API that returns a buffer has a lower floor.

**Recorded** in [Munire](https://github.com/struere/munire/blob/main/benchmarks/PASS12.md).

### Keep closures out of the module body

91 `pcall` closures at load time were inlined into the top level of Premere. Reading names from
compact strings took its native code from 89.9 KB to 35.3 KB.

**Recorded** in [Premere](https://github.com/struere/premere/blob/main/docs/DESIGN.md).

## Correctness

### Do not raise at level 3 from a local helper

At `-O2` Luau inlines small local functions, which removes a stack level. `error(message, 3)`
then loses the caller's line, though it works at `-O1` and in most tests. Have the helper return
the message, and raise at level 2 in the public function. Where that costs too much, give the
helper an unused `...`: Luau does not inline variadic functions. Since Luau 0.749 `@noinline` says
the same directly, but an older compiler, such as the one in Lune 0.11.2, rejects the file.

**Checked** by [facts.luau](../checks/facts.luau).

### Close a coroutine that died of an error

A dead coroutine keeps its arguments on its error stack for as long as something refers to it.
Call `coroutine.close` when it fails.

**Checked** by [facts.luau](../checks/facts.luau).

### Do not start a pooled coroutine with a payload in `...`

A function's `...` stays alive until it returns, so a worker that loops keeps its first payload.
Use named parameters and clear them, or start the worker empty.

**Checked** by [facts.luau](../checks/facts.luau).

### Write range checks so NaN fails

NaN gets past `if value < 1 then error()`. Write `if not (value >= 1) then error()`.

**Checked** by [facts.luau](../checks/facts.luau).

### Turning NaN into an integer depends on the processor

`string.char(0 / 0)` raises on x64 and gives byte 0 on ARM64, so a check that relies on the error works
on one of them only. Test `value ~= value` before the conversion. Celer's byte arrays refused `NaN`
beside a numeric string on x64 and sent it as 0 on an Apple M1.

**Recorded** in [Celer](https://github.com/struere/celer/blob/main/CHANGELOG.md).

### A pattern can be malformed and still run

Luau reports a bad string pattern only when matching reaches the bad part, so one successful call
does not validate a pattern from a user.

**Checked** by [facts.luau](../checks/facts.luau).

### A script timeout can stop a call half way

Roblox stops a script that runs too long by raising an error inside whatever it is running. A
module that keeps scratch buffers between calls can then be left half-written. Munire 0.4.0
padded SHA-2 on the assumption that the end of its block was still zero from the last call.
After one stopped call, every later SHA-2 and Ed25519 result was wrong until the module reloaded.
Its AEAD, HMAC and random generator had the same kind of bug.

- Assume module scratch holds anything when a call starts, and write every byte before you read
  it.
- Order updates to shared state so that stopping after any step leaves it usable, for example
  by counting an attempt before making it.
- Test it. Load the module with a `buffer` library whose k-th call raises, for every k in a
  sample, then fill the kept buffers with junk and check that later calls still give the right
  results. Munire's
  [Interrupt.luau](https://github.com/struere/munire/blob/main/tests/Harness/Interrupt.luau)
  does this in Lune.

**Recorded** in [Munire](https://github.com/struere/munire/blob/main/CHANGELOG.md), 0.5.0.

### Allocate before writing a secret

`buffer.create`, a table constructor and string building can each fail when memory runs out. If a
secret is already in module scratch, it stays there. Make every allocation a call needs first,
then stage the key, or keep it in a buffer that belongs to the call. Reviews found this in
Munire's key generation, signing, AEAD opening, KMAC and keyed BLAKE3, and once where the
allocation was hidden in the first call to a shared hash, which built a table. Test it the same way as a timeout, with only `buffer.create` raising.

**Recorded** in [Munire](https://github.com/struere/munire/blob/main/CHANGELOG.md), 0.4.0 and
0.5.0.

### Assume every callback changes your state

- Validate all arguments before storing any of them.
- After a callback or a yield, check that you still own what you held. A generation counter
  catches a replacement.
- Do not swap-remove from a list that another loop is walking, since it hides the moved element.
  Leave a hole and compact it later.

Each of these was a real bug, in Movere, Purgare, Premere and Fluere.

**Recorded** in [Purgare](https://github.com/struere/purgare/blob/main/docs/DESIGN.md) and
[Fluere](https://github.com/struere/fluere/blob/main/docs/DESIGN.md).

## Testing in Lune

### A spec that hangs passes

If a script's main thread yields and nothing resumes it, Lune exits with success. Start each
spec that could block with [`Gate.watchdog`](../shared/tests/Harness/Gate.luau).

**Checked** by [lune.luau](../checks/lune.luau).

### A cancelled timer can still hold the process open

Once the scheduler has started a `task.delay`, cancelling it does not let Lune exit before its
deadline. Cancelling before anything yields does. Poll with short waits instead: Celer's release
gate went from 504 s to 108 s with that and six specs at a time.

**Checked** by [lune.luau](../checks/lune.luau).

### Wait for a condition, not for one frame

On a loaded CI runner a `task.wait()` resumed before a thread deferred earlier. Use
`Gate.waitUntil`, which checks a condition up to a deadline.

**Recorded** from a CI failure in Nuntiare. It did not reproduce on an idle machine.

### Run timed specs alone

A hashing spec took 0.29 s alone and 0.78 s beside others on a CI runner, over its limit. Run
specs with time limits one at a time.

**Recorded** from a CI failure in Celer.

### Fake Roblox data ages with Lune

`@lune/roblox` carries a snapshot of Roblox's classes and enums. Roblox renamed `KeyCode.Unknown` to
`None` and keeps the old name working, but Lune 0.11.2 knows only `None` and 0.10.4 only `Unknown`.
Code that lists enum items sees the new name in Roblox, so identify an item by its value, not by
`Name`. Premere went by the name, so it accepted `None` as a key.

**Recorded** from the update to Lune 0.11.2.

### Read a weak table in another function

Waiting for a collection with `if weak[1] == nil` in the allocating loop can wait forever: the
value just read stays in a register, where the collector finds it. That loop ended after about 200
passes in Lune 0.10.4 and not within 1.5 million in 0.11.2. Read it in a function that is not
inlined, or use `Gate.collected`, which calls `next`. If a leak appears only in a spec, check the
spec's own frame first.

**Recorded** from Celer's specs, on the update to Lune 0.11.2.

### Prove that a new spec can fail

Put the bug back in a scratch copy, and check that the spec fails for the reason you expect. One
spec for a fixed bug failed on the old code only because it called an option that did not exist.
Then run the specs interpreted, native, and on the minified build.

**Recorded** while fixing Movere.
