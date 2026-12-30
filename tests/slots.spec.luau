--!strict
-- Run from the repository root: lune run tests/slots.spec.luau
-- tools/slots.luau finds the same slow method however its class and object are written.
local fs = require("@lune/fs")
local process = require("@lune/process")

local DIR = `build/slots-{math.random(0, 0x7fffffff)}`
fs.writeDir(`{DIR}/src`)

local function scan(source: string): string
	fs.writeFile(`{DIR}/src/init.luau`, `local C = \{}\nC.__index = C\n{source}`)
	local result = process.exec("lune", { "run", "tools/slots.luau", DIR })
	assert(result.ok, result.stdout .. result.stderr)
	return result.stdout
end

local UPDATE = "function C:Update() end\n"
local FIELDS = "alpha = 1, bravo = 2, charlie = 3, delta = 4, echo = 5, foxtrot = 6, golf = 7, hotel = 8"
-- Any name works, as long as the control below finds it slow.
local method = "Update"
local control = `function make() return setmetatable(\{ {FIELDS} }, C) end`
if string.find(scan(UPDATE .. control), "^0 slow") then
	for _, name in { "Get", "Set", "Fire", "Stop", "Play", "Step", "Clean", "Count" } do
		if not string.find(scan(`function C:{name}() end\n{control}`), "0 slow", 1, true) then
			method = name
			break
		end
	end
end

local plain = `function C:{method}() end\n`
local cases = {
	control = plain .. control,
	["one field a line"] = `{plain}function make()\n\treturn setmetatable(\{\n\t\t{string.gsub(FIELDS, ", ", ",\n\t\t")},\n\t}, C)\nend`,
	["a comment after the brace"] = `{plain}function make()\n\treturn setmetatable(\{ -- alpha = \{\n\t\t{FIELDS}\n\t}, C)\nend`,
	["a cast"] = `{plain}function make() return setmetatable(\{ {FIELDS} } :: Data, C) end`,
	["a local"] = `{plain}function make()\n\tlocal self: any = \{ {FIELDS} }\n\treturn setmetatable(self :: any, C)\nend`,
	["inside another constructor"] = `{plain}function make() return \{ inner = setmetatable(\{ {FIELDS} }, C) } end`,
	["a generic method"] = `function C:{method}<T>(value: T) end\n{control}`,
	["a function with self"] = `function C.{method}<T>(self: any, value: T) end\n{control}`,
	["an assigned method"] = `C.{method} = shared\n{control}`,
}
for label, source in cases do
	local out = scan(source)
	assert(string.find(out, `C:{method} `, 1, true) and string.find(out, "1 slow method(s), 0 object(s)", 1, true), `{label}: {out}`)
end

local stale = scan(`{plain}function other()\n\tlocal self = \{ {FIELDS} }\nend\nfunction make(self)\n\treturn setmetatable(self, C)\nend`)
assert(string.find(stale, "0 slow method(s), 1 object(s)", 1, true), `another function's local: {stale}`)
local long = scan(`{plain}function make() return setmetatable(\{ {string.rep("x", 40)} = 1 }, C) end`)
assert(string.find(long, "32 characters or more", 1, true) and string.find(long, "0 slow method(s), 1 object(s)", 1, true), long)

fs.removeDir(DIR)
print("slots.spec passed")
