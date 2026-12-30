-- The checks on the Luau inside Lune, from the repository root:
--   lune run checks/lune.luau                     behaviour, then what is special to Lune
--   lune run checks/lune.luau times [--native]    timings, as tab-separated microseconds
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local function load(source: string, name: string, native: boolean): () -> any
	local bytecode = luau.compile(source, { optimizationLevel = 2, debugLevel = 1 })
	return luau.load(bytecode, { debugName = name, codegenEnabled = native }) :: any
end

if process.args[1] == "times" then
	-- `require` leaves a module interpreted, so load the cases by hand.
	local native = table.find(process.args, "--native") ~= nil
	local function module(name: string): any
		return load(fs.readFile(`checks/timed/{name}.luau`), name, native)()
	end
	local Timer = module("timer")
	for _, name in { "additions", "indexing", "loops", "calls", "tables", "bytes", "offsets", "objects", "growth", "functions", "numbers" } do
		for _, case in module(name) do
			local result = Timer.run(case)
			print(`{result.name}\t{result.before * 1e6}\t{result.after * 1e6}`)
		end
	end
	return
end

for _, fact in require("./facts") do
	fact.run(function(source)
		return load(source, "chunk", true)
	end)
	print(`ok   {fact.name}`)
end

local HOT = [[
local function hot()
	local state = 0
	for i = 1, 200000 do
		state = bit32.bxor(state * 3, i)
	end
	return state
end
return hot]]
local function fastest(run: () -> any): number
	local best = math.huge
	for _ = 1, 7 do
		local start = os.clock()
		run()
		best = math.min(best, os.clock() - start)
	end
	return best
end
local plain = fastest(load(HOT, "hot", false)())
local native = fastest(load(HOT, "hot", true)())
local isolated = fastest((luau.load(HOT, { codegenEnabled = true, environment = { bit32 = bit32 } }) :: any)())
assert(native < plain, "code generation works without an environment")
assert(isolated > native * 4, "an environment no longer turns code generation off")
assert(isolated > plain * 1.5, "an environment no longer turns fast calls off")
print("ok   luau.load with an environment runs interpreted and without fast calls")

-- Runs `source` as a script of its own; returns how long the process took.
local function script(source: string): (any, number)
	local path = `build/check-{math.random(0, 0x7fffffff)}.luau`
	fs.writeDir("build")
	fs.writeFile(path, source)
	local start = os.clock()
	local result = process.exec("lune", { "run", path })
	local seconds = os.clock() - start
	fs.removeFile(path)
	return result, seconds
end

local stuck = script(`print("before") coroutine.yield() error("not reached")`)
assert(stuck.ok and string.find(stuck.stdout, "before"), "a script whose main thread never resumes fails now")
print("ok   a script whose main thread yields for good exits with success")

local started, slow =
	script(`local task = require("@lune/task") local timer = task.delay(3, print) task.wait(0.05) task.cancel(timer)`)
local unstarted, quick = script(`local task = require("@lune/task") task.cancel(task.delay(3, print))`)
assert(started.ok and unstarted.ok)
assert(slow > 2.5 and quick < 2.5, string.format("took %.1f s and %.1f s", slow, quick))
print("ok   a cancelled timer holds the process open to its deadline, once the scheduler has started it")
print(`ok   checked on {_VERSION}`)
