--!strict
--!native
--!optimize 2
-- Inlining, closures, protected calls and `select`.
local COUNT = 2000

local Module = {}
function Module.add(a: number, b: number): number
	return a + b
end
local function add(a: number, b: number): number
	return a + b
end

local function callField(): number
	local total = 0
	for i = 1, COUNT do
		total += Module.add(i, 1)
	end
	return total
end

local function callLocal(): number
	local total = 0
	for i = 1, COUNT do
		total += add(i, 1)
	end
	return total
end

local function protectClosure(): number
	local total = 0
	for i = 1, COUNT do
		local _, value = pcall(function()
			return i + 1
		end)
		total += value
	end
	return total
end

local function addOne(value: number): number
	return value + 1
end

local function protectDirect(): number
	local total = 0
	for i = 1, COUNT do
		local _, value = pcall(addOne, i)
		total += value
	end
	return total
end

local function captureWritten(value: number): () -> number
	local function read(): number
		return value
	end
	value += 1
	return read
end

local function captureFinished(value: number): () -> number
	local finished = value + 1
	return function(): number
		return finished
	end
end

local function countOpen(...: any): number
	return select("#", ...)
end

local function countSingle(...: any): number
	return (select("#", ...))
end

local function sumPacked(...: number): number
	local total = 0
	for _, value in { ... } do
		total += value
	end
	return total
end

local function sumSelected(...: number): number
	local total = 0
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		total += value
	end
	return total
end

return {
	{ name = "inlined local function instead of a module field", before = callField, after = callLocal },
	{ name = "pcall(f, x) instead of pcall(closure)", before = protectClosure, after = protectDirect },
	{
		name = "capture a local that is never reassigned",
		before = function(): number
			local total = 0
			for i = 1, COUNT do
				total += captureWritten(i)()
			end
			return total
		end,
		after = function(): number
			local total = 0
			for i = 1, COUNT do
				total += captureFinished(i)()
			end
			return total
		end,
	},
	{
		name = "return (select(...)) instead of return select(...)",
		before = function(): number
			local total = 0
			for i = 1, COUNT do
				total += countOpen(i, 2, 3)
			end
			return total
		end,
		after = function(): number
			local total = 0
			for i = 1, COUNT do
				total += countSingle(i, 2, 3)
			end
			return total
		end,
	},
	{
		name = "select in a loop instead of { ... }",
		before = function(): number
			local total = 0
			for i = 1, COUNT do
				total += sumPacked(i, 2, 3, 4)
			end
			return total
		end,
		after = function(): number
			local total = 0
			for i = 1, COUNT do
				total += sumSelected(i, 2, 3, 4)
			end
			return total
		end,
	},
}
