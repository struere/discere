--!strict
-- Copies the shared files into a library and pins them, from this repository's root:
--   lune run tools/pin.luau <library folder>
-- Files keep their path: shared/tests/Harness/Gate.luau becomes tests/Harness/Gate.luau. The
-- library gets a discere.json naming the commit and each file's hash, and the spec that fails
-- when a copy drifts from it. Only committed files can be pinned.

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Release = require("../shared/tools/lib/release")
local Toolchain = require("../shared/tools/lib/toolchain")

local function git(...: string): string
	return (string.gsub(Toolchain.check("git", { ... }).stdout, "%s+$", ""))
end

local function main()
	local target = process.args[1]
	assert(#process.args == 1 and fs.isDir(target), "usage: lune run tools/pin.luau <library folder>")
	assert(fs.isFile(`{target}/default.project.json`), `{target} is not a library: no default.project.json`)
	assert(git("status", "--porcelain", "--", "shared") == "", "commit the changes to shared/ first")

	local files: { [string]: string } = {}
	for _, file in Release.files("shared") do
		local source = Release.normalize(fs.readFile(`shared/{file}`))
		local folder = string.match(file, "^(.*)/[^/]+$")
		fs.writeDir(`{target}/{folder}`)
		fs.writeFile(`{target}/{file}`, source)
		files[file] = serde.hash("sha256", source)
		print(`copied {file}`)
	end
	local pin = {
		repository = "https://github.com/struere/discere",
		commit = git("rev-parse", "HEAD"),
		files = files,
	}
	fs.writeFile(`{target}/discere.json`, serde.encode("json", pin, true) .. "\n")
	print(`pinned to {pin.commit}`)
end

local ok, problem = pcall(main)
if not ok then
	print(problem)
	process.exit(1)
end
