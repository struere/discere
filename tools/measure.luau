--!strict
-- Times every case in checks/timed on the standalone Luau and on Lune's, interpreted and as
-- native code, from the repository root (about a minute):
--   lune run tools/measure.luau                        prints the table
--   lune run tools/measure.luau "Core i7-12700F, x64"  also writes docs/MEASUREMENTS.md,
--                                                      or MEASUREMENTS-ARM64.md on ARM64
-- On a CPU with efficiency cores, run it through shared/benchmarks/pinned.ps1.

local fs = require("@lune/fs")
local process = require("@lune/process")

local Toolchain = require("../shared/tools/lib/toolchain")

local PROCESSES = 3
local TIE = 0.03

local LUAU, LUNE = Toolchain.pinned("luau"), string.match(_VERSION, "^%S+ (.+)$")
local ENGINES = {
	{ title = `Luau {LUAU}, interpreted`, program = "luau", args = { "-O2", "checks/standalone.luau", "-a", "times" } },
	{
		title = `Luau {LUAU}, native`,
		program = "luau",
		args = { "-O2", "--codegen", "checks/standalone.luau", "-a", "times" },
	},
	{ title = `Lune {LUNE}, interpreted`, program = "lune", args = { "run", "checks/lune.luau", "times" } },
	{ title = `Lune {LUNE}, native`, program = "lune", args = { "run", "checks/lune.luau", "times", "--native" } },
}

local names: { string } = {}
local ratios: { [string]: { [number]: { number } } } = {}
for _ = 1, PROCESSES do
	for engine, command in ENGINES do
		local output = Toolchain.check(command.program, command.args).stdout
		for name, before, after in string.gmatch(output, "([^\t\r\n]+)\t([%d%.e%-]+)\t([%d%.e%-]+)") do
			if ratios[name] == nil then
				table.insert(names, name)
				ratios[name] = { {}, {}, {}, {} }
			end
			table.insert(ratios[name][engine], (tonumber(before) :: number) / (tonumber(after) :: number))
		end
	end
end
assert(#names > 0, "nothing was timed")

local lines = {
	"| Change | "
		.. ENGINES[1].title
		.. " | "
		.. ENGINES[2].title
		.. " | "
		.. ENGINES[3].title
		.. " | "
		.. ENGINES[4].title
		.. " |",
	"|---|---:|---:|---:|---:|",
}
for _, name in names do
	local cells = {}
	for engine in ENGINES do
		local values = ratios[name][engine]
		assert(#values == PROCESSES, `{name}: {ENGINES[engine].title} did not time it`)
		table.sort(values)
		local low, middle, high = values[1], values[2], values[3]
		local tie = math.abs(middle - 1) <= TIE or (low <= 1 and high >= 1)
		cells[engine] = string.format(if tie then "%.2f (tie)" else "**%.2f**", middle)
	end
	table.insert(lines, `| {string.gsub(name, "|", "\\|")} | {table.concat(cells, " | ")} |`)
end
local report = table.concat(lines, "\n")
print(report)

local machine = process.args[1]
if machine then
	local arm = process.arch == "aarch64"
	fs.writeFile(
		if arm then "docs/MEASUREMENTS-ARM64.md" else "docs/MEASUREMENTS.md",
		`# Measurements{if arm then " on ARM64" else ""}\n\nWritten by \`lune run tools/measure.luau\` on {machine}. Do not edit it by hand.\n\n`
			.. "How many times as fast the change makes the code: above 1 it helps, below 1 it hurts.\n"
			.. `Each figure is the median of {PROCESSES} processes, each the median of 41 alternating rounds.\n`
			.. `A result within {TIE * 100}% of 1, or with processes on both sides of it, is a tie. The cases are in\n`
			.. "[checks/timed](../checks/timed); [FINDINGS.md](FINDINGS.md) says what to make of them.\n\n"
			.. `The Lune version after the \`+\` is the Luau it embeds: 0.{string.match(_VERSION, "%+(%d+)")}.\n\n{report}\n`
	)
end
