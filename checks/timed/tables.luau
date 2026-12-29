--!strict
--!native
--!optimize 2
-- Building small tables.
local template = { id = 0, x = 0, y = 0, z = 0, health = 0, state = 0 }

local function cloneThenSet(): number
	local total = 0
	for i = 1, 2000 do
		local row = table.clone(template)
		row.id = i
		row.x = i
		row.y = i
		row.z = i
		row.health = i
		row.state = i
		total += row.id + row.state
	end
	return total
end

local function literal(): number
	local total = 0
	for i = 1, 2000 do
		local row = { id = i, x = i, y = i, z = i, health = i, state = i }
		total += row.id + row.state
	end
	return total
end

local function addKeyLater(): number
	local total = 0
	for i = 1, 2000 do
		local item: any = { id = i, value = i }
		item.owner = i
		total += item.owner
	end
	return total
end

local function reserveKey(): number
	local total = 0
	for i = 1, 2000 do
		local item: any = { id = i, value = i, owner = false }
		item.owner = i
		total += item.owner
	end
	return total
end

local function sevenKeys(): number
	local total = 0
	for i = 1, 2000 do
		local item = { a = i, b = i, c = i, d = i, e = i, f = i, g = i }
		total += item.a + item.g
	end
	return total
end

local function eightKeys(): number
	local total = 0
	for i = 1, 2000 do
		local item = { a = i, b = i, c = i, d = i, e = i, f = i, g = i, h = i }
		total += item.a + item.h
	end
	return total
end

local function nineKeys(): number
	local total = 0
	for i = 1, 2000 do
		local item = { a = i, b = i, c = i, d = i, e = i, f = i, g = i, h = i, k = i }
		total += item.a + item.h
	end
	return total
end

return {
	{ name = "literal row instead of clone and assign", before = cloneThenSet, after = literal },
	{ name = "reserve a key as `false` in the constructor", before = addKeyLater, after = reserveKey },
	{ name = "seven keys instead of eight", before = eightKeys, after = sevenKeys },
	{ name = "eight keys instead of nine", before = nineKeys, after = eightKeys },
}
