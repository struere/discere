# Discere

*Discere*, Latin "to learn". What building the Struere libraries taught about fast, correct Luau
for Roblox, with scripts that check it, and the test tooling those libraries share.

Part of [Struere](https://github.com/struere).

## What is here

| | |
|---|---|
| [docs/FINDINGS.md](docs/FINDINGS.md) | The rules, each with its evidence and how far it was tested |
| [docs/REJECTED.md](docs/REJECTED.md) | Ideas that lost, so nobody repeats them unchanged |
| [docs/MEASUREMENTS.md](docs/MEASUREMENTS.md) | Generated timings in standalone Luau and in Lune, interpreted and native, on x64 |
| [docs/MEASUREMENTS-ARM64.md](docs/MEASUREMENTS-ARM64.md) | The same on an Apple M1 |
| [checks](checks) | The scripts behind them |
| [tools/slots.luau](tools/slots.luau) | Lists methods that are slow to call because of how fields are named |
| [shared](shared) | Test files the libraries copy |

Four to read first:

- [Check which Luau your Lune embeds](docs/FINDINGS.md#check-which-luau-your-lune-embeds)
- [Giving a chunk an environment turns native code off](docs/FINDINGS.md#giving-a-chunk-an-environment-turns-native-code-off)
- [Keep method names out of a crowded hash slot](docs/FINDINGS.md#keep-method-names-out-of-a-crowded-hash-slot)
- [Do not raise at level 3 from a local helper](docs/FINDINGS.md#do-not-raise-at-level-3-from-a-local-helper)

None of the timings come from Roblox itself. Results that belong to one library stay in that
library's own documents.

## Run the checks

Needs [Rokit](https://github.com/rojo-rbx/rokit). From the repository root:

```sh
rokit install
lune run tools/verify.luau     # everything with a yes or no answer, as in CI
lune run tools/measure.luau    # the timings, about a minute
```

After updating Luau or Lune in `rokit.toml`, run both. A check that fails means a finding no
longer holds: correct the entry. To rewrite the measurements, name the processor. ARM64 machines write
their own file:

```sh
lune run tools/measure.luau "Apple M1, ARM64"
```

On Windows, for a CPU with efficiency cores:

```sh
powershell -NoProfile -ExecutionPolicy Bypass -File shared/benchmarks/pinned.ps1 lune run tools/measure.luau "Core i7-12700F, x64"
```

## Check a library's field names

```sh
lune run tools/slots.luau ../fluere ../nuntiare
```

It lists each method whose name shares a hash slot with two or more fields, which makes calling it
slower. Rename a private field and run it again.

## Use the shared files

| File | What it does |
|---|---|
| `tests/Harness/Loader.luau` | Loads ModuleScripts in Lune with a fake `script` and globals, interpreted or native |
| `tests/Harness/Gate.luau` | Fails a spec that hangs; helpers for yielding and garbage collection |
| `tools/lib/toolchain.luau` | Runs programs and holds them to the versions in `rokit.toml` |
| `tools/lib/release.luau` | Compares a built model with its source, module by module |
| `tools/tests/native_loader.spec.luau` | Fails if `--native` specs are not really native |
| `tools/tests/discere.spec.luau` | Fails if a copy differs from the pinned one |
| `benchmarks/pinned.ps1` | Runs a command on the performance cores only (Windows) |

Copy them into a library, replacing its versions, with:

```sh
lune run tools/pin.luau ../nuntiare
```

This writes `discere.json`, which names the commit and each file's hash. The library stays
self-contained and changes only when someone pins it again. Change a shared file here, never
in a library.

## Add a finding

Put it in [docs/FINDINGS.md](docs/FINDINGS.md) once something measured or broke. Give the rule, the
evidence with the version it ran on, and a check when one can reproduce it. Timings go in
[checks/timed](checks/timed) as a pair of functions that return the same value.

## License

[MIT](LICENSE)
