# Measurements

Written by `lune run tools/measure.luau` on Core i7-12700F, x64. Do not edit it by hand.

How many times as fast the change makes the code: above 1 it helps, below 1 it hurts.
Each figure is the median of 3 processes, each the median of 41 alternating rounds.
A result within 3% of 1, or with processes on both sides of it, is a tie. The cases are in
[checks/timed](../checks/timed); [FINDINGS.md](FINDINGS.md) says what to make of them.

The Lune version after the `+` is the Luau it embeds: 0.748.

| Change | Luau 0.751.0, interpreted | Luau 0.751.0, native | Lune 0.11.2+748, interpreted | Lune 0.11.2+748, native |
|---|---:|---:|---:|---:|
| wrap every addition, 16 rounds unrolled | **0.95** | **2.62** | **0.93** | **2.61** |
| wrap every addition, one round a pass | **0.95** | 0.98 (tie) | **0.94** | 0.97 (tie) |
| bit32.bor(at - low, 0) on a table index | **0.68** | **0.78** | **0.81** | **0.77** |
| step *= 0.5 instead of bit32.rshift(step, 1) | **1.18** | **1.08** | **1.11** | **1.08** |
| generic instead of numeric loop, cheap body | **1.44** | **1.20** | **1.60** | **1.19** |
| generic instead of numeric loop, callback | 1.02 (tie) | **0.86** | **1.05** | **0.84** |
| copy an upvalue table to a local | **1.82** | **1.10** | **1.46** | **1.10** |
| call a builtin without an `any` cast | **2.08** | **7.06** | **1.74** | **7.82** |
| named parameters instead of `...` | **1.36** | **1.81** | **1.49** | **1.99** |
| literal row instead of clone and assign | **1.36** | **1.52** | **1.25** | **1.42** |
| reserve a key as `false` in the constructor | **1.99** | **2.27** | **2.03** | **2.72** |
| seven keys instead of eight | **1.07** | **1.05** | **1.04** | **1.03** |
| eight keys instead of nine | **1.20** | **1.33** | **1.22** | **1.37** |
| string.char and writestring instead of writeu8 | **3.21** | **0.86** | **6.17** | **0.68** |
| buffer lookup table instead of an array | **1.05** | **1.46** | **1.07** | **1.46** |
| four readu8 instead of readu32 and shifts | **1.24** | 0.99 (tie) | **1.04** | 1.00 (tie) |
| shift and mask a buffer offset instead of multiplying it | **0.92** | **1.64** | **0.95** | **1.64** |
| method name that shares no slot with two fields | **1.15** | **1.57** | **1.27** | **2.11** |
| same slot for a field in both of two layouts | **1.29** | **2.24** | **1.12** | **2.72** |
| false instead of nil in a field behind __index | **2.18** | **5.75** | **1.94** | **7.75** |
| copy an inherited method into the class | **1.45** | **2.24** | **1.61** | **3.12** |
| fill {} instead of a constructor with one key | **1.59** | **1.54** | **1.47** | **1.57** |
| one constructor instead of filling {} | **1.66** | **2.32** | **1.58** | **2.88** |
| table.insert instead of list[#list + 1] | 1.01 (tie) | 0.98 (tie) | **1.25** | 0.99 (tie) |
| own counter instead of table.insert | **1.18** | **1.36** | **1.05** | **1.47** |
| table.create instead of growing a list | **1.29** | **1.82** | **1.37** | **1.90** |
| {} instead of table.create for a dictionary | **1.08** | **1.06** | **1.08** | **1.10** |
| clone a prefilled table for keys known at run time | **2.27** | **2.16** | **2.17** | **2.85** |
| table.concat instead of ..= in a loop | **2.75** | **3.11** | **1.80** | **2.68** |
| inlined local function instead of a module field | **3.55** | **5.98** | **3.10** | **6.04** |
| pcall(f, x) instead of pcall(closure) | **1.47** | **1.61** | **1.43** | **1.29** |
| capture a local that is never reassigned | **1.59** | **1.59** | **1.66** | **2.01** |
| return (select(...)) instead of return select(...) | **1.60** | **2.09** | **1.41** | **2.28** |
| select in a loop instead of { ... } | **1.75** | **2.02** | **1.27** | **2.76** |
| annotate number parameters | 1.00 (tie) | 1.02 (tie) | 1.01 (tie) | 1.03 (tie) |
| annotate vector parameters | **0.97** | **2.59** | 0.99 (tie) | **3.02** |
| vector.dot instead of its components | **1.35** | 0.99 (tie) | **1.77** | 1.00 (tie) |
| x ^ 2 instead of math.pow(x, 2) | **2.60** | **1.65** | **1.45** | **1.78** |
| x // 1 instead of math.floor(x) | **0.75** | 0.99 (tie) | **0.94** | 1.01 (tie) |
| math.max instead of if | **1.04** | **1.06** | **1.16** | **1.05** |
| math.clamp instead of math.min and math.max | **1.04** | 1.00 (tie) | 0.99 (tie) | 1.03 (tie) |
| i % 8 instead of bit32.band(i, 7) | **0.75** | 1.00 (tie) | **1.04** | 1.00 (tie) |
