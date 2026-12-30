# Measurements on ARM64

Written by `lune run tools/measure.luau` on Apple M1, ARM64. Do not edit it by hand.

How many times as fast the change makes the code: above 1 it helps, below 1 it hurts.
Each figure is the median of 3 processes, each the median of 41 alternating rounds.
A result within 3% of 1, or with processes on both sides of it, is a tie. The cases are in
[checks/timed](../checks/timed); [FINDINGS.md](FINDINGS.md) says what to make of them.

The Lune version after the `+` is the Luau it embeds: 0.748.

| Change | Luau 0.751.0, interpreted | Luau 0.751.0, native | Lune 0.11.2+748, interpreted | Lune 0.11.2+748, native |
|---|---:|---:|---:|---:|
| wrap every addition, 16 rounds unrolled | **0.90** | **2.65** | **0.93** | **2.66** |
| wrap every addition, one round a pass | **0.89** | 1.00 (tie) | **0.91** | 1.00 (tie) |
| bit32.bor(at - low, 0) on a table index | **0.74** | **0.66** | **0.77** | **0.66** |
| step *= 0.5 instead of bit32.rshift(step, 1) | **1.11** | **1.59** | **1.16** | **1.40** |
| generic instead of numeric loop, cheap body | **1.25** | **1.06** | **1.43** | **1.06** |
| generic instead of numeric loop, callback | **1.15** | 1.01 (tie) | **1.14** | 1.02 (tie) |
| copy an upvalue table to a local | 1.03 (tie) | 1.00 (tie) | **1.58** | 1.00 (tie) |
| call a builtin without an `any` cast | **1.99** | **4.09** | **2.04** | **7.24** |
| named parameters instead of `...` | **1.25** | **1.69** | **1.37** | **1.91** |
| literal row instead of clone and assign | **1.21** | **1.39** | **1.24** | **1.39** |
| reserve a key as `false` in the constructor | **1.63** | **1.97** | **1.62** | **2.15** |
| seven keys instead of eight | **1.04** | 1.03 (tie) | **1.05** | 1.01 (tie) |
| eight keys instead of nine | **1.27** | **1.41** | **1.21** | **1.41** |
| string.char and writestring instead of writeu8 | **2.67** | **1.31** | **3.64** | **0.48** |
| buffer lookup table instead of an array | **0.57** | **1.26** | 1.00 (tie) | **1.27** |
| four readu8 instead of readu32 and shifts | **1.42** | 0.99 (tie) | **1.15** | 1.00 (tie) |
| method name that shares no slot with two fields | **1.13** | **1.51** | **1.15** | **2.25** |
| same slot for a field in both of two layouts | **1.31** | **2.03** | **1.23** | **4.47** |
| false instead of nil in a field behind __index | 1.01 (tie) | **3.63** | **1.68** | **6.26** |
| copy an inherited method into the class | **1.28** | **1.84** | **1.41** | **2.72** |
| fill {} instead of a constructor with one key | **1.51** | **1.44** | **1.37** | **1.40** |
| one constructor instead of filling {} | **1.42** | **2.15** | **1.44** | **2.51** |
| table.insert instead of list[#list + 1] | **1.27** | **1.49** | **1.14** | **1.37** |
| own counter instead of table.insert | **1.32** | **1.21** | **1.40** | **1.16** |
| table.create instead of growing a list | **1.74** | **1.64** | **1.42** | **1.73** |
| {} instead of table.create for a dictionary | **1.07** | **1.06** | **1.10** | **1.13** |
| clone a prefilled table for keys known at run time | **1.96** | **2.18** | **1.84** | **2.78** |
| table.concat instead of ..= in a loop | **5.23** | **4.94** | **5.26** | **3.93** |
| inlined local function instead of a module field | **4.63** | **3.42** | **3.12** | **3.39** |
| pcall(f, x) instead of pcall(closure) | **1.51** | **1.55** | **1.54** | **1.48** |
| capture a local that is never reassigned | **1.47** | **1.55** | **1.74** | **1.93** |
| return (select(...)) instead of return select(...) | **1.52** | **1.74** | **1.79** | **2.61** |
| select in a loop instead of { ... } | **1.53** | **1.84** | **1.31** | **3.29** |
| annotate number parameters | 0.99 (tie) | 1.01 (tie) | 1.00 (tie) | 1.01 (tie) |
| annotate vector parameters | 0.99 (tie) | **2.21** | 1.00 (tie) | **3.62** |
| vector.dot instead of its components | **1.60** | 1.02 (tie) | **1.96** | 1.00 (tie) |
| x ^ 2 instead of math.pow(x, 2) | **1.89** | **2.17** | **1.35** | **2.19** |
| x // 1 instead of math.floor(x) | 1.02 (tie) | 1.01 (tie) | **1.04** | 1.01 (tie) |
| math.max instead of if | **1.68** | 0.97 (tie) | **1.06** | **0.96** |
| math.clamp instead of math.min and math.max | **1.04** | 1.00 (tie) | **1.18** | **1.08** |
| i % 8 instead of bit32.band(i, 7) | **1.11** | 1.02 (tie) | **1.17** | 1.03 (tie) |
