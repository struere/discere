--!strict
-- Times pairs of functions that must return the same value. Runs on any engine.
export type Case = { name: string, before: () -> any, after: () -> any }
export type Result = { name: string, before: number, after: number }

local ROUNDS = 41
local ROUND_SECONDS = 0.002

local Timer = {}

local function median(times: { number }): number
	table.sort(times)
	return times[(#times + 1) // 2]
end

-- Both sides run in every round, in alternating order, so drift in the machine's speed
-- reaches both. Medians, in seconds a call.
function Timer.run(case: Case): Result
	local expected = case.before()
	assert(case.after() == expected, `{case.name}: the two versions disagree`)

	local start, calls = os.clock(), 0
	repeat
		case.before()
		case.after()
		calls += 1
	until os.clock() - start >= ROUND_SECONDS * 5
	calls = math.max(1, math.ceil(calls / 5))

	local function time(run: () -> any): number
		local began = os.clock()
		for _ = 1, calls do
			run()
		end
		return (os.clock() - began) / calls
	end
	local before, after = table.create(ROUNDS), table.create(ROUNDS)
	for round = 1, ROUNDS do
		if round % 2 == 0 then
			before[round] = time(case.before)
			after[round] = time(case.after)
		else
			after[round] = time(case.after)
			before[round] = time(case.before)
		end
	end
	return { name = case.name, before = median(before), after = median(after) }
end

return Timer
