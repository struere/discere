-- Run from the repository root: lune run tests/pin.spec.luau
-- shared/tools/tests/discere.spec.luau accepts exact copies and rejects a drifted one.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local DIR = `build/pin-{math.random(0, 0x7fffffff)}`
fs.writeDir(DIR)
local SPEC = fs.readFile("shared/tools/tests/discere.spec.luau")
fs.writeFile(`{DIR}/spec.luau`, SPEC)
local pin = { commit = string.rep("a", 40), files = { ["copy.luau"] = serde.hash("sha256", "one\ntwo\n") } }
fs.writeFile(`{DIR}/discere.json`, serde.encode("json", pin))

local function passes(source: string): boolean
	fs.writeFile(`{DIR}/copy.luau`, source)
	return process.exec("lune", { "run", "spec.luau" }, { cwd = DIR }).ok
end
assert(passes("one\ntwo\n"), "an exact copy")
assert(passes("one\r\ntwo\r\n"), "line endings do not matter")
assert(not passes("one\nthree\n"), "a changed copy")
fs.removeFile(`{DIR}/copy.luau`)
assert(not process.exec("lune", { "run", "spec.luau" }, { cwd = DIR }).ok, "a missing copy")
fs.removeDir(DIR)
print("pin.spec passed")
