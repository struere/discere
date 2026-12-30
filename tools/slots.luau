--!strict
-- Lists the methods that are slower to call because the hash slot of their name starts or
-- continues a chain of the object's fields, from this repository's root:
--   lune run tools/slots.luau ../fluere ../nuntiare
-- Reads setmetatable({ ... }, Class), and setmetatable(name, Class) after `local name = { ... }`
-- in the same function. It prints every other setmetatable whose class has methods, since
-- those were not checked. Fields added after construction are not seen.

local fs = require("@lune/fs")
local process = require("@lune/process")

local Layout = require("../checks/layout")
local Release = require("../shared/tools/lib/release")

type Token = { text: string, name: boolean, line: number, first: boolean }

-- Names and single characters. Comments go, and a string becomes one token of its text.
local function tokenize(source: string): { Token }
	local tokens: { Token } = {}
	local at, line, lineStart = 1, 1, 1
	local function skipTo(finish: number)
		for newline in string.gmatch(string.sub(source, at, finish), "()\n") do
			line += 1
			lineStart = at + newline :: number
		end
		at = finish + 1
	end
	local function closing(pattern: string, from: number): number
		local _, finish = string.find(source, pattern, from)
		return finish or #source
	end
	while at <= #source do
		local rest = string.sub(source, at, at + 1)
		local char = string.sub(rest, 1, 1)
		local level = string.match(source, "^%-?%-?%[(=*)%[", at)
		if level and (char == "[" or rest == "--") then
			skipTo(closing(`%]{level}%]`, at))
		elseif rest == "--" then
			skipTo(closing("[^\n]*", at))
		elseif char == '"' or char == "'" or char == "`" then
			local finish = at + 1
			while finish < #source and string.sub(source, finish, finish) ~= char do
				finish += if string.sub(source, finish, finish) == "\\" then 2 else 1
			end
			table.insert(tokens, { text = string.sub(source, at, finish), name = false, line = line, first = false })
			skipTo(finish)
		elseif string.find(char, "%s") then
			skipTo(closing("%s+", at))
		else
			local word = string.match(source, "^[%w_]+", at)
			local text = word or char
			table.insert(tokens, { text = text, name = word ~= nil, line = line, first = at == lineStart })
			at += #text
		end
	end
	return tokens
end

-- The field names of the table constructor that opens at `open`, and where it closes.
local function constructor(tokens: { Token }, open: number): ({ string }, number)
	local keys = {}
	local depth, at = 0, open
	while tokens[at] do
		local text = tokens[at].text
		if text == "{" or text == "(" or text == "[" then
			depth += 1
		elseif text == "}" or text == ")" or text == "]" then
			depth -= 1
			if depth == 0 then
				return keys, at
			end
		elseif depth == 1 and tokens[at].name and tokens[at + 1] and tokens[at + 1].text == "=" then
			local before = tokens[at - 1].text
			if before == "{" or before == "," or before == ";" then
				table.insert(keys, text)
			end
		end
		at += 1
	end
	return keys, at
end

local function describe(keys: { string }, method: string): string
	local size = #Layout.slots(keys)
	local slot = bit32.band(Layout.hash(method), size - 1)
	local found = {}
	for _, key in keys do
		if bit32.band(Layout.hash(key), size - 1) == slot then
			table.insert(found, key)
		end
	end
	return if #found > 1 then `shares slot {slot} with {table.concat(found, ", ")}` else `slot {slot} is part of another chain`
end

type Object = { class: string, line: number, keys: { string }? }

local function scan(path: string): (number, number)
	local tokens = tokenize(Release.normalize(fs.readFile(path)))
	local methods: { [string]: { string } } = {}
	local objects: { Object } = {}
	local locals: { [string]: { string } } = {}
	local function text(at: number): string
		return if tokens[at] then tokens[at].text else ""
	end
	-- Skips `:: type` up to the comma or parenthesis that ends the argument.
	local function argumentEnd(at: number): number
		local depth = 0
		while tokens[at] do
			local char = text(at)
			if depth == 0 and (char == "," or char == ")") then
				break
			elseif char == "(" or char == "{" or char == "[" then
				depth += 1
			elseif char == ")" or char == "}" or char == "]" then
				depth -= 1
			end
			at += 1
		end
		return at
	end

	for at, token in tokens do
		if token.first and (token.text == "function" or (token.text == "local" and text(at + 1) == "function")) then
			-- A local of an earlier function is another table.
			table.clear(locals)
		end
		if token.first and token.text == "function" then
			local class, separator, method = text(at + 1), text(at + 2), text(at + 3)
			local isMethod = separator == ":"
			if separator == "." then
				local open = at + 4
				while tokens[open] and text(open) ~= "(" do
					open += 1
				end
				isMethod = text(open + 1) == "self"
			end
			if isMethod then
				methods[class] = methods[class] or {}
				table.insert(methods[class], method)
			end
		elseif token.first and token.name and text(at + 1) == "." and text(at + 3) == "=" and tokens[at + 4].name then
			-- Class.Method = shared
			local method, value = text(at + 2), text(at + 4)
			local constant = tonumber(value) ~= nil or value == "true" or value == "false" or value == "nil"
			if not constant and string.sub(method, 1, 1) ~= "_" then
				methods[token.text] = methods[token.text] or {}
				table.insert(methods[token.text], method)
			end
		elseif token.text == "local" and tokens[at + 1] and text(at + 1) ~= "function" then
			-- local name = {  or  local name: type = {
			local equals = at + 2
			while tokens[equals] and tokens[equals].line == token.line and text(equals) ~= "=" do
				equals += 1
			end
			if text(equals) == "=" and text(equals + 1) == "{" then
				locals[text(at + 1)] = constructor(tokens, equals + 1)
			else
				locals[text(at + 1)] = nil :: any
			end
		elseif token.text == "setmetatable" and text(at + 1) == "(" and text(at - 2) ~= "typeof" then
			local first = at + 2
			local keys: { string }?
			local finish = first
			if text(first) == "{" then
				keys, finish = constructor(tokens, first)
			elseif tokens[first] and (text(first + 1) == "," or text(first + 1) == ":") then
				keys = locals[text(first)]
			end
			local class = argumentEnd(finish + 1) + 1
			table.insert(objects, { class = text(class), line = token.line, keys = keys })
		end
	end

	local slow, unread, seen = 0, 0, {}
	for _, object in objects do
		local list, keys = methods[object.class], object.keys
		if list == nil then
			continue
		end
		local long = false
		for _, key in keys or {} do
			long = long or #key >= 32
		end
		if keys == nil or #keys == 0 or long then
			unread += 1
			print(`{path}:{object.line}: {object.class} not checked: {if long then "a field name of 32 characters or more" else "no fields found"}`)
			continue
		end
		local id = `{object.class} {table.concat(keys, " ")}`
		if not seen[id] then
			seen[id] = true
			for _, method in list do
				if #method < 32 and Layout.isSlow(keys, method) then
					slow += 1
					print(`{path}:{object.line}: {object.class}:{method} {describe(keys, method)}`)
				end
			end
		end
	end
	return slow, unread
end

local function main()
	assert(#process.args > 0, "usage: lune run tools/slots.luau <library folder>...")
	local slow, unread = 0, 0
	for _, library in process.args do
		assert(fs.isDir(`{library}/src`), `{library} has no src folder`)
		for _, file in Release.files(`{library}/src`) do
			if string.sub(file, -5) == ".luau" then
				local found, skipped = scan(`{library}/src/{file}`)
				slow += found
				unread += skipped
			end
		end
	end
	print(`{slow} slow method(s), {unread} object(s) not checked`)
end

local ok, problem = pcall(main)
if not ok then
	print(problem)
	process.exit(1)
end
