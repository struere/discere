-- A function past the compiler's limits runs interpreted, without a warning:
--   lune run checks/oversized.luau
-- Writes the same loop with a small and a large body, then times both as native code on
-- Lune's Luau and on the standalone one, which only compiles files natively.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

-- 400 steps still compile and 500 do not (Luau 0.694, 0.740 and 0.748 on x64, 0.751 on both
-- x64 and ARM64). The ratio is only 3.6 on an Apple M1, whose interpreter is fast.
local SMALL, LARGE = 300, 1000
local DIR = `build/oversized-{math.random(0, 0x7fffffff)}`

local function source(steps: number): string
	local step = [[
a = bit32.bxor(bit32.lrotate(a, 5), b + i)
b = bit32.bxor(bit32.lrotate(b, 7), c + i)
c = bit32.bxor(bit32.lrotate(c, 9), d + i)
d = bit32.bxor(bit32.lrotate(d, 3), a + i)
]]
	return "--!native\n--!optimize 2\nreturn function()\nlocal a, b, c, d = 1, 2, 3, 4\n"
		.. `for i = 1, {200000 // steps} do\n{string.rep(step, steps)}end\nreturn a + b + c + d\nend\n`
end

local TIMER = [[
return function(small, large)
	local function fastest(run)
		local best = math.huge
		for _ = 1, 5 do
			local start = os.clock()
			run()
			best = math.min(best, os.clock() - start)
		end
		return best
	end
	return fastest(large) / fastest(small)
end
]]

local function check(engine: string, ratio: number)
	assert(ratio > 2, string.format("%s: the large function is only %.1fx slower", engine, ratio))
	print(string.format("ok   %s: a function that is too large runs %.1fx slower", engine, ratio))
end

local function native(text: string): any
	return (luau.load(luau.compile(text, { optimizationLevel = 2 }), { codegenEnabled = true }) :: any)()
end
check(_VERSION, native(TIMER)(native(source(SMALL)), native(source(LARGE))))

fs.writeDir(DIR)
fs.writeFile(`{DIR}/small.luau`, source(SMALL))
fs.writeFile(`{DIR}/large.luau`, source(LARGE))
fs.writeFile(`{DIR}/timer.luau`, TIMER)
fs.writeFile(`{DIR}/main.luau`, `print(require("./timer")(require("./small"), require("./large")))`)
local result = process.exec("luau", { "-O2", "--codegen", `{DIR}/main.luau` })
fs.removeDir(DIR)
assert(result.ok, result.stderr)
check("standalone Luau", assert(tonumber(string.match(result.stdout, "[%d%.]+"))))
