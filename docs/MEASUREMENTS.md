# Measurements

Written by `lune run tools/measure.luau` on Core i7-12700F, x64. Do not edit it by hand.

How many times as fast the change makes the code: above 1 it helps, below 1 it hurts.
Each figure is the median of 3 processes, each the median of 41 alternating rounds.
A result within 3% of 1, or with processes on both sides of it, is a tie. The cases are in
[checks/timed](../checks/timed); [FINDINGS.md](FINDINGS.md) says what to make of them.

The Lune version after the `+` is the Luau it embeds: 0.748.

| Change | Luau 0.751.0, interpreted | Luau 0.751.0, native | Lune 0.11.2+748, interpreted | Lune 0.11.2+748, native |
|---|---:|---:|---:|---:|
| wrap every addition, 16 rounds unrolled | **0.94** | **2.62** | **0.93** | **2.61** |
| wrap every addition, one round a pass | **0.96** | 0.98 (tie) | **0.94** | 0.98 (tie) |
| bit32.bor(at - low, 0) on a table index | **0.69** | **0.77** | **0.81** | **0.77** |
| step *= 0.5 instead of bit32.rshift(step, 1) | **1.17** | **1.07** | **1.12** | **1.08** |
| generic instead of numeric loop, cheap body | **1.44** | **1.19** | **1.57** | **1.19** |
| generic instead of numeric loop, callback | **1.04** | **0.86** | **1.06** | **0.85** |
| copy an upvalue table to a local | **1.78** | **1.10** | **1.45** | **1.12** |
| call a builtin without an `any` cast | **2.08** | **7.08** | **1.78** | **7.93** |
| named parameters instead of `...` | **1.37** | **1.83** | **1.51** | **2.01** |
| literal row instead of clone and assign | **1.39** | **1.51** | **1.28** | **1.41** |
| reserve a key as `false` in the constructor | **2.02** | **2.29** | **2.06** | **2.75** |
| seven keys instead of eight | **1.09** | **1.05** | **1.04** | **1.03** |
| eight keys instead of nine | **1.20** | **1.32** | **1.23** | **1.41** |
| string.char and writestring instead of writeu8 | **3.11** | **0.82** | **6.02** | **0.67** |
| buffer lookup table instead of an array | **1.04** | **1.46** | **1.10** | **1.48** |
| four readu8 instead of readu32 and shifts | **1.25** | 0.99 (tie) | **1.05** | 1.01 (tie) |
