--!strict
--!native
--!optimize 2
-- `for i = 1, #list` against `for i, value in list`, with a cheap body and with a callback.
local list = table.create(100)
for i = 1, 100 do
	list[i] = i
end

local function sumGeneric(): number
	local list, total = list, 0
	for _ = 1, 200 do
		for _, value in list do
			total += value
		end
	end
	return total
end

local function sumNumeric(): number
	local list, total = list, 0
	for _ = 1, 200 do
		for i = 1, #list do
			total += list[i]
		end
	end
	return total
end

local function filterGeneric<T>(from: { T }, keep: (T, number) -> boolean): { T }
	local out, count = {}, 0
	for i, value in from do
		if keep(value, i) then
			count += 1
			out[count] = value
		end
	end
	return out
end

local function filterNumeric<T>(from: { T }, keep: (T, number) -> boolean): { T }
	local out, count = {}, 0
	for i = 1, #from do
		local value = from[i]
		if keep(value, i) then
			count += 1
			out[count] = value
		end
	end
	return out
end

local function even(value: number): boolean
	return value % 2 == 0
end

local function readLocal(): number
	local values, total = list, 0
	for _ = 1, 2000 do
		for i = 1, 8 do
			total += values[i]
		end
	end
	return total
end

local function readUpvalue(): number
	local total = 0
	for _ = 1, 2000 do
		for i = 1, 8 do
			total += list[i]
		end
	end
	return total
end

return {
	{ name = "generic instead of numeric loop, cheap body", before = sumNumeric, after = sumGeneric },
	{
		name = "generic instead of numeric loop, callback",
		before = function(): number
			local total = 0
			for _ = 1, 50 do
				total += #filterNumeric(list, even)
			end
			return total
		end,
		after = function(): number
			local total = 0
			for _ = 1, 50 do
				total += #filterGeneric(list, even)
			end
			return total
		end,
	},
	{
		name = "copy an upvalue table to a local",
		before = readUpvalue,
		after = readLocal,
	},
}
