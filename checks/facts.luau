--!strict
-- Behaviour the findings rely on, each with a yes or no answer. Runs on any engine:
-- `load(source)` compiles a chunk and returns it.
local Layout = require("./layout")

type Load = (source: string) -> () -> any
export type Fact = { name: string, run: (load: Load) -> () }

local function collected(weak: { any }): boolean
	for _ = 1, 3000 do
		if next(weak) == nil then
			return true
		end
		local garbage = table.create(100)
		for i = 1, 100 do
			garbage[i] = { string.rep("x", 100), table.create(32, i) }
		end
	end
	return next(weak) == nil
end

local function weakTable(): { any }
	return setmetatable({}, { __mode = "v" }) :: any
end

-- The message a caller sees from an API whose check raises through a helper.
local function reported(load: Load, level: number, helper: string, call: string): string
	local api =
		load(`--!optimize {level}\n{helper}\nreturn function(value)\n\tif value == nil then\n\t\t{call}\n\tend\nend`)()
	local caller = load(`--!optimize {level}\nreturn function(api)\n\n\n\tapi(nil)\n\treturn 1\nend`)()
	local ok, message = pcall(caller, api)
	assert(not ok)
	return message
end

local facts: { Fact } = {
	{
		name = "error level 3 through a local helper loses the caller's line at -O2, not at -O1",
		run = function(load)
			local helper = "local function check(message) error(message, 3) end"
			assert(string.find(reported(load, 1, helper, "check('bad')"), ":5: bad$"), "-O1 names the line")
			assert(reported(load, 2, helper, "check('bad')") == "bad", "-O2 loses the line")
		end,
	},
	{
		name = "a variadic helper is not inlined, so level 3 keeps the line",
		run = function(load)
			local helper = "local function check(message, ...) error(message, 3) end"
			for level = 1, 2 do
				assert(string.find(reported(load, level, helper, "check('bad')"), ":5: bad$"))
			end
		end,
	},
	{
		name = "level 2 from the public function itself keeps the line",
		run = function(load)
			for level = 1, 2 do
				assert(string.find(reported(load, level, "", "error('bad', 2)"), ":5: bad$"))
			end
		end,
	},
	{
		name = "a coroutine that died of an error keeps its arguments until it is closed",
		run = function()
			local function dead(close: boolean): ({ any }, thread)
				local weak = weakTable()
				local thread = coroutine.create(function(_: any)
					error("failed")
				end)
				local argument = {}
				weak[1] = argument
				coroutine.resume(thread, argument)
				if close then
					coroutine.close(thread)
				end
				return weak, thread
			end
			local open, openThread = dead(false)
			assert(not collected(open) and coroutine.status(openThread) == "dead")
			local closed, closedThread = dead(true)
			assert(collected(closed) and coroutine.status(closedThread) == "dead")
		end,
	},
	{
		name = "a suspended coroutine keeps its first `...` alive; a cleared parameter is freed",
		run = function()
			local function idle(body: (...any) -> ()): ({ any }, thread)
				local weak, thread = weakTable(), coroutine.create(body)
				local argument = {}
				weak[1] = argument
				coroutine.resume(thread, argument)
				coroutine.resume(thread)
				return weak, thread
			end
			local variadic, first = idle(function(...)
				while true do
					coroutine.yield()
				end
			end)
			assert(not collected(variadic) and coroutine.status(first) == "suspended")
			local named, second = idle(function(argument: any)
				argument = nil
				while true do
					coroutine.yield()
				end
			end)
			assert(collected(named) and coroutine.status(second) == "suspended")
		end,
	},
	{
		name = "a malformed string pattern only errors when matching reaches the bad part",
		run = function()
			assert(pcall(string.find, "abc", "^x[") == true)
			assert(pcall(string.find, "xbc", "^x[") == false)
		end,
	},
	{
		name = "NaN passes a `value < 1` check and fails `not (value >= 1)`",
		run = function()
			local nan = 0 / 0
			assert(not (nan < 1) and not (nan >= 1))
		end,
	},
	{
		name = "a constructor's keys land in the slots that layout.luau predicts",
		run = function(load)
			local random = 1
			local function nextInteger(count: number): number
				random = random * 48271 % 0x7FFFFFFF
				return random % count + 1
			end
			for _ = 1, 300 do
				local keys, used = {}, {}
				for _ = 1, nextInteger(20) do
					local key = "_" .. string.rep(string.char(96 + nextInteger(26)), nextInteger(3)) .. nextInteger(9)
					if not used[key] then
						used[key] = true
						table.insert(keys, key)
					end
				end
				-- A table without an array part is walked in slot order.
				local walked = {}
				for key in load(`return \{ {table.concat(keys, " = 1, ")} = 1 }`)() do
					table.insert(walked, key)
				end
				local expected = {}
				for _, key in Layout.slots(keys) do
					if key then
						table.insert(expected, key)
					end
				end
				assert(table.concat(walked, " ") == table.concat(expected, " "), table.concat(keys, " "))
			end
		end,
	},
}

return facts
