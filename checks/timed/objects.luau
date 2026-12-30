--!strict
--!native
--!optimize 2
-- Method calls and field reads on objects with a metatable. layout.luau explains the slots.
local COUNT = 5000

local Counter: any = {}
Counter.__index = Counter

-- `Update` shares its hash slot with `_version` and `_equals`; `Peek` shares one with nothing.
function Counter:Update()
	self._value += 1
end

function Counter:Peek()
	self._value += 1
end

local function newCounter(): any
	return setmetatable({
		_kind = 1,
		_flags = 0,
		_value = 0,
		_version = 1,
		_equals = false,
		_subs = false,
		_subsLen = 0,
		_subIndex = false,
	}, Counter)
end

local function callShared(): number
	local counter = newCounter()
	for _ = 1, COUNT do
		counter:Update()
	end
	return counter._value
end

local function callAlone(): number
	local counter = newCounter()
	for _ = 1, COUNT do
		counter:Peek()
	end
	return counter._value
end

-- The same eight keys: in `matching`, `value` lands in the slot it has in `small`.
local small: any = { id = 1, value = 2, kind = 3 }
local matching: any = { kind = 3, id = 1, value = 2, x = 0, y = 0, z = 0, w = 0, r = 0 }
local differing: any = { x = 0, y = 0, z = 0, w = 0, r = 0, kind = 3, id = 1, value = 2 }

local function readValues(first: any, second: any): number
	local objects, total = { first, second }, 0
	for i = 1, COUNT do
		total += objects[i % 2 + 1].value
	end
	return total
end

local function countNil(): number
	local object: any, count = setmetatable({ id = 1 }, Counter), 0
	for _ = 1, COUNT do
		if object.owner == nil then
			count += 1
		end
	end
	return count
end

local function countFalse(): number
	local object: any, count = setmetatable({ id = 1, owner = false }, Counter), 0
	for _ = 1, COUNT do
		if object.owner == false then
			count += 1
		end
	end
	return count
end

local Base: any = {}
Base.__index = Base
function Base:Hit()
	self.hits += 1
end
local Derived: any = setmetatable({}, Base)
Derived.__index = Derived
local Copied: any = { Hit = Base.Hit }
Copied.__index = Copied

local function hit(class: any): number
	local object: any = setmetatable({ hits = 0 }, class)
	for _ = 1, COUNT do
		object:Hit()
	end
	return object.hits
end

return {
	{ name = "method name that shares no slot with two fields", before = callShared, after = callAlone },
	{
		name = "same slot for a field in both of two layouts",
		before = function(): number
			return readValues(small, differing)
		end,
		after = function(): number
			return readValues(small, matching)
		end,
	},
	{ name = "false instead of nil in a field behind __index", before = countNil, after = countFalse },
	{
		name = "copy an inherited method into the class",
		before = function(): number
			return hit(Derived)
		end,
		after = function(): number
			return hit(Copied)
		end,
	},
}
