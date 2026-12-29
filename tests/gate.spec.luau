-- Run from the repository root: lune run tests/gate.spec.luau
local fs = require("@lune/fs")
local process = require("@lune/process")
local task = require("@lune/task")

local Gate = require("../shared/tests/Harness/Gate")

local DIR = `build/gate-{math.random(0, 0x7fffffff)}`
fs.writeDir(DIR)
local function script(name: string, body: string): (any, number)
	fs.writeFile(`{DIR}/{name}.luau`, `local Gate = require("../../shared/tests/Harness/Gate")\n{body}`)
	local start = os.clock()
	local result = process.exec("lune", { "run", `{DIR}/{name}.luau` })
	return result, os.clock() - start
end

local stuck = script("stuck", "Gate.watchdog(0.3) coroutine.yield()")
assert(not stuck.ok and string.find(stuck.stdout, "FAILED: the spec never finished", 1, true), "a stuck spec fails")
local done, seconds = script("done", `local finish = Gate.watchdog() require("@lune/task").wait(0.1) finish()`)
assert(done.ok and seconds < 5, `a finished spec exits promptly: {seconds} s`)
local raised = script("raised", `Gate.watchdog(1) error("broken")`)
assert(not raised.ok, "a spec that raises fails")
fs.removeDir(DIR)

local ran = false
task.delay(0.05, function()
	ran = true
end)
Gate.waitUntil(function()
	return ran
end)
assert(ran, "waitUntil waits for the condition")
local start = os.clock()
Gate.waitUntil(function()
	return false
end)
assert(os.clock() - start < 3, "waitUntil gives up")

local gate, log = Gate.new(), {}
for i = 1, 2 do
	task.spawn(function()
		gate.hold()
		table.insert(log, i)
	end)
end
gate.release(2)
gate.release(1)
Gate.expectLog(log, "2 1", "release order")
assert(#log == 0 and not pcall(gate.release, 1), "a thread is released once")
assert(not pcall(Gate.expectLog, { "a" }, "b", "wrong log"))

local weak, kept = setmetatable({ {} }, { __mode = "v" }) :: any, {}
assert(Gate.collected(weak), "a free table is collected")
weak[1] = kept
assert(not Gate.collected(weak) and kept ~= nil, "a kept table is not")
print("gate.spec passed")
