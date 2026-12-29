-- Run from the repository root: lune run tests/loader.spec.luau [--native]
local fs = require("@lune/fs")
local process = require("@lune/process")

local Loader = require("../shared/tests/Harness/Loader")

local DIR = `build/loader-{math.random(0, 0x7fffffff)}`
fs.writeDir(`{DIR}/lib/Folder`)
fs.writeFile(
	`{DIR}/lib/init.luau`,
	[[
--!strict
local Child = require(script.Child)
local Deep = require(script.Folder.Deep)
return { child = Child, deep = Deep, name = script.Name, host = script.Child.Tag, game = game, missing = missing }
]]
)
fs.writeFile(
	`{DIR}/lib/Child.luau`,
	`return \{ parent = script.Parent.Name, sibling = require(script.Parent.Folder.Deep) }`
)
fs.writeFile(`{DIR}/lib/Folder/Deep.luau`, "return { up = script.Parent.Parent.Name }")

local game = { Name = "fake" }
local loader = Loader.new({ game = game }, { [`{DIR}/lib/Child`] = { Name = "Child", Tag = "hosted" } })
assert(loader.native == (table.find(process.args, "--native") ~= nil))
local host = loader.hosts[`{DIR}/lib/Child`]
host.Parent = { Name = "lib", Folder = { Deep = { __path = `{DIR}/lib/Folder/Deep` } } }
local library = loader:require(`{DIR}/lib/init.luau`)
assert(library.name == "lib" and library.child.parent == "lib" and library.deep.up == "lib", "the script tree")
assert(library.child.sibling == library.deep, "a module loads once per loader")
assert(library.host == "hosted", "a spec can supply a module's instance")
assert(library.game == game and library.missing == nil, "globals")
assert(
	loader:require(`{DIR}/lib/init.luau`) == library
		and Loader.new():require(`{DIR}/lib/Folder/Deep.luau`) ~= library.deep
)
fs.removeDir(DIR)
print("loader.spec passed")
