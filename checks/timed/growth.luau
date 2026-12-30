--!strict
--!native
--!optimize 2
-- Filling tables and strings.
local COUNT = 1000

local function fillEmpty(): number
	local total = 0
	for i = 1, COUNT do
		local item: any = {}
		item.id = i
		item.x = i
		item.y = i
		item.z = i
		total += item.id + item.z
	end
	return total
end

local function fillPartial(): number
	local total = 0
	for i = 1, COUNT do
		local item: any = { id = i }
		item.x = i
		item.y = i
		item.z = i
		total += item.id + item.z
	end
	return total
end

local function construct(): number
	local total = 0
	for i = 1, COUNT do
		local item: any = { id = i, x = i, y = i, z = i }
		total += item.id + item.z
	end
	return total
end

local function appendLength(): number
	local total = 0
	for _ = 1, 20 do
		local list = {}
		for i = 1, 100 do
			list[#list + 1] = i
		end
		total += #list
	end
	return total
end

local function appendInsert(): number
	local total = 0
	for _ = 1, 20 do
		local list = {}
		for i = 1, 100 do
			table.insert(list, i)
		end
		total += #list
	end
	return total
end

local function appendCounter(): number
	local total = 0
	for _ = 1, 20 do
		local list, count = {}, 0
		for i = 1, 100 do
			count += 1
			list[count] = i
		end
		total += #list
	end
	return total
end

local function appendIndex(): number
	local total = 0
	for _ = 1, 20 do
		local list = {}
		for i = 1, 100 do
			list[i] = i
		end
		total += #list
	end
	return total
end

local function appendSized(): number
	local total = 0
	for _ = 1, 20 do
		local list = table.create(100)
		for i = 1, 100 do
			list[i] = i
		end
		total += #list
	end
	return total
end

local names, template = table.create(12), {} :: { [string]: any }
for i = 1, 12 do
	names[i] = `field{i}`
	template[names[i]] = false
end

local function dictionary(new: () -> any): number
	local total = 0
	for i = 1, 100 do
		local out = new()
		for _, name in names do
			out[name] = i
		end
		total += out.field7
	end
	return total
end

local words = table.create(16, "word")

local function joinOperator(): number
	local total = 0
	for _ = 1, 100 do
		local text = ""
		for i = 1, 16 do
			text ..= words[i]
		end
		total += #text
	end
	return total
end

local function joinConcat(): number
	local total = 0
	for _ = 1, 100 do
		local pieces = table.create(16)
		for i = 1, 16 do
			pieces[i] = words[i]
		end
		total += #table.concat(pieces)
	end
	return total
end

return {
	{ name = "fill {} instead of a constructor with one key", before = fillPartial, after = fillEmpty },
	{ name = "one constructor instead of filling {}", before = fillEmpty, after = construct },
	{ name = "table.insert instead of list[#list + 1]", before = appendLength, after = appendInsert },
	{ name = "own counter instead of table.insert", before = appendInsert, after = appendCounter },
	{ name = "table.create instead of growing a list", before = appendIndex, after = appendSized },
	{
		name = "{} instead of table.create for a dictionary",
		before = function(): number
			return dictionary(function(): any
				return table.create(12)
			end)
		end,
		after = function(): number
			return dictionary(function(): any
				return {}
			end)
		end,
	},
	{
		name = "clone a prefilled table for keys known at run time",
		before = function(): number
			return dictionary(function(): any
				return {}
			end)
		end,
		after = function(): number
			return dictionary(function(): any
				return table.clone(template)
			end)
		end,
	},
	{ name = "table.concat instead of ..= in a loop", before = joinOperator, after = joinConcat },
}
