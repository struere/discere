# Findings

What the [Struere](https://github.com/struere) libraries learned about writing fast, correct
Luau for Roblox. Each entry gives a rule, the evidence, and where it stands:

- **Checked**: a script in [checks](../checks) reproduces it on standalone Luau 0.751 and
  on Lune 0.11.2, which embeds 0.748.
- **Timed**: [MEASUREMENTS.md](MEASUREMENTS.md) has the current figures.
- **Recorded**: measured once, in the library named. Measure again before relying on it.

None of the timings come from Roblox. Its clients interpret Luau and only servers run native
code, so read both columns. What was tried and did not help is in [REJECTED.md](REJECTED.md).

## Engines and measuring

### Check which Luau your Lune embeds

`print(_VERSION)` shows it after the `+`. Lune 0.10.4 embeds Luau 0.694, and an old compiler can
reverse a result: there,
[wrapping every addition](#in-native-code-wrap-every-addition-of-straight-line-integer-code) gained
nothing and made Munire's SHA-256 0.8 times as fast, where 0.748 and 0.751 make both 2.6 times as fast.
Lune 0.11.2 embeds 0.748 and agrees with standalone 0.751 on the direction of every timed case.
Sizes can still differ, mostly interpreted. Repeat native measurements taken in Lune 0.10.4.

**Timed** on 0.11.2. The figures for 0.10.4 are recorded here only.

### Giving a chunk an environment turns native code off

`luau.load(source, { environment = env, codegenEnabled = true })` runs interpreted and without
fast calls, and says nothing. It took longer than plain interpreted code. The specs and
benchmarks of 11 libraries were labelled native and were not. Pass globals in as parameters
of a wrapping function instead, as [Loader.luau](../shared/tests/Harness/Loader.luau) does.

**Checked** by [lune.luau](../checks/lune.luau), and in each library by
[native_loader.spec.luau](../shared/tools/tests/native_loader.spec.luau).

### A function that is too large runs interpreted, without a warning

In a module marked `--!native`, a straight-line loop body of 1,600 simple statements compiled
and one of 2,000 did not, on Luau 0.694, 0.740 and 0.748 (x64). Results stay correct and the
speed drops by 7 to 17 times. All 80 rounds of SHA-512 in one function hit this. Time each large
hot function both ways in the release gate, and require a ratio well under the measured one.

**Checked** by [oversized.luau](../checks/oversized.luau).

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

**Recorded** in [Celer](https://github.com/struere/celer/blob/main/docs/DESIGN.md).

### Lune's scheduler is not Roblox's

Lune replaces `coroutine.resume`. Resuming an idle coroutine takes about 0.33 µs in Lune 0.11.2 and
0.04 µs in standalone Luau, and Celer's whole hand-off took 0.9 µs against 0.14 µs. Code that starts many threads looks slower in Lune
than it is.

**Recorded** in [Celer](https://github.com/struere/celer/blob/main/docs/DESIGN.md).

## Performance

### In native code, wrap every addition of straight-line integer code

`bit32.bor(a + b, 0)` keeps a 32-bit sum in an integer register, where a plain `+` goes through
floating point. In long unrolled code, wrap each addition and not only the final sum. That
was 2.6 times as fast in the timed case, in Munire's SHA-256, and 2.8 times in its BLAKE3.
Interpreted it is 5% to 18% slower. Write the two-argument form: `bit32.bor(a + b)` is the same
native on 0.748, but 1.3 times slower interpreted.

It gains nothing in a short loop, where one round is one pass.

**Timed**, and recorded in [Munire](https://github.com/struere/munire/blob/main/docs/DESIGN.md).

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

### Build a table in one constructor, with every key

Assigning a key that the constructor lacks makes the table grow. Reserve it with `false`: about
twice as fast. A literal with constant keys is also faster than `table.clone` and assignment.
Keep hot objects at eight keys or fewer, since the ninth doubles the hash part. Nuntiare's
signal gained more by going from eight keys to seven, but the timed case shows only 5%.

**Timed**, and recorded in [Nuntiare](https://github.com/struere/nuntiare/blob/main/docs/DESIGN.md).

### Choose the loop form by its body

`for i, value in list` is faster with a cheap body in both modes. When the body calls a
function, a numeric loop is faster native and about level interpreted.

**Timed**, and recorded in [Servare](https://github.com/struere/servare/blob/main/docs/DESIGN.md).

### Copy a table to a local before a loop that indexes it

It saves reading the upvalue on every pass. It matters only in tight loops: AES gained 10%,
while Movere and Fluere measured ties.

**Timed**, and recorded in [Munire](https://github.com/struere/munire/blob/main/docs/DESIGN.md).

### Pick byte tricks by mode

`string.char(table.unpack(...))` with one `buffer.writestring` is 3 times as fast as a `writeu8`
loop interpreted, and slower native. Unpack at most 4,096 values at a time. A `buffer` lookup
table is as fast as an array interpreted and faster native.

**Timed**, and recorded in [Celer](https://github.com/struere/celer/blob/main/docs/DESIGN.md)
and [Tingere](https://github.com/struere/tingere/blob/main/docs/DESIGN.md).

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

### A pattern can be malformed and still run

Luau reports a bad string pattern only when matching reaches the bad part, so one successful call
does not validate a pattern from a user.

**Checked** by [facts.luau](../checks/facts.luau).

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
