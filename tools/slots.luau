--!strict
-- Lists the methods that are slower to call because their name shares a hash slot with two or
-- more fields of the object, from this repository's root:
--   lune run tools/slots.luau ../fluere ../nuntiare
-- Reads constructors written one field a line: setmetatable({ ... }, Class), or a local table
-- passed to setmetatable later. Fields added after construction are not seen.

local fs = require("@lune/fs")
local process = require("@lune/process")

local Layout = require("../checks/layout")
local Release = require("../shared/tools/lib/release")

local function sharing(keys: { string }, method: string): string
	local size = 1
	while size < #keys do
		size *= 2
	end
	local slot = bit32.band(Layout.hash(method), size - 1)
	local found = {}
	for _, key in keys do
		if bit32.band(Layout.hash(key), size - 1) == slot then
			table.insert(found, key)
		end
	end
	return if #found > 0 then `shares slot {slot} with {table.concat(found, ", ")}` else `slot {slot} holds a moved key`
end

local function scan(path: string): number
	local methods: { [string]: { string } } = {}
	local objects: { { class: string, line: number, keys: { string } } } = {}
	local locals: { [string]: { string } } = {}
	local open: { keys: { string }, indent: string, name: string?, line: number }? = nil
	local number = 0
	for line in string.gmatch(Release.normalize(fs.readFile(path)) .. "\n", "([^\n]*)\n") do
		number += 1
		local class, method = string.match(line, "^function ([%w_]+):([%w_]+)%(")
		if class == nil then
			class, method = string.match(line, "^function ([%w_]+)%.([%w_]+)%(self%f[^%w_]")
		end
		if class and method then
			methods[class] = methods[class] or {}
			table.insert(methods[class], method)
		end
		local current = open
		if current then
			local key = string.match(line, `^{current.indent}\t([%a_][%w_]*) = `)
			if key then
				table.insert(current.keys, key)
			elseif string.sub(line, 1, #current.indent + 1) == current.indent .. "}" then
				local closing = string.match(line, "^%s*}, ([%w_]+)%)")
				if closing then
					table.insert(objects, { class = closing, line = current.line, keys = current.keys })
				elseif current.name then
					locals[current.name] = current.keys
				end
				open = nil
			end
		else
			local indent = string.match(line, "^(\t*).*setmetatable%({$")
			local tableIndent, name = string.match(line, "^(\t*)local ([%w_]+)[^=]* = {$")
			if indent then
				open = { keys = {}, indent = indent, line = number }
			elseif tableIndent and name then
				open = { keys = {}, indent = tableIndent, name = name, line = number }
			end
			local passed, metatable = string.match(line, "setmetatable%(([%w_]+), ([%w_]+)%)")
			if passed and metatable and locals[passed] then
				table.insert(objects, { class = metatable, line = number, keys = locals[passed] })
			end
		end
	end

	local slow, seen = 0, {}
	for _, object in objects do
		local id = `{object.class} {table.concat(object.keys, " ")}`
		if #object.keys > 0 and methods[object.class] and not seen[id] then
			seen[id] = true
			for _, method in methods[object.class] do
				if #method < 32 and Layout.isSlow(object.keys, method) then
					slow += 1
					print(`{path}:{object.line}: {object.class}:{method} {sharing(object.keys, method)}`)
				end
			end
		end
	end
	return slow
end

local function main()
	assert(#process.args > 0, "usage: lune run tools/slots.luau <library folder>...")
	local slow = 0
	for _, library in process.args do
		assert(fs.isDir(`{library}/src`), `{library} has no src folder`)
		for _, file in Release.files(`{library}/src`) do
			if string.sub(file, -5) == ".luau" then
				slow += scan(`{library}/src/{file}`)
			end
		end
	end
	print(`{slow} method(s) share a slot`)
end

local ok, problem = pcall(main)
if not ok then
	print(problem)
	process.exit(1)
end
