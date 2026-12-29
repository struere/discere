--!strict
-- Everything that has a yes or no answer, run the same way locally and in CI:
--   lune run tools/verify.luau            (from the repository root)
-- The specs of the shared files, the behaviour checks on both engines, and that the
-- documents agree with the repository. tools/measure.luau does the timings.

local fs = require("@lune/fs")
local process = require("@lune/process")

local Release = require("../shared/tools/lib/release")
local Toolchain = require("../shared/tools/lib/toolchain")

local function run(program: string, args: { string })
	local result = Toolchain.check(program, args)
	print(`ok   {program} {table.concat(args, " ")}`)
	return result
end

local function checkDocuments()
	local documents = { "README.md" }
	for _, file in Release.files("docs") do
		table.insert(documents, `docs/{file}`)
	end
	for _, document in documents do
		local folder = string.match(document, "^(.*/)") or ""
		local text = Release.normalize(fs.readFile(document))
		for link in string.gmatch(text, "%]%(([^%)]+)%)") do
			if string.find(link, "^https://") == nil then
				local file, anchor = string.match(link, "^([^#]*)#?(.*)$")
				local path = string.gsub(folder .. (file :: string), "[^/]+/%.%./", "")
				if file == "" then
					path = document
				end
				assert(fs.isFile(path) or fs.isDir(path), `{document} links to a missing {link}`)
				if anchor ~= "" then
					local found = false
					for heading in string.gmatch("\n" .. fs.readFile(path), "\n#+ ([^\r\n]+)") do
						local slug = string.gsub(string.gsub(string.lower(heading), "[^%w%s_%-]", ""), " ", "-")
						found = found or slug == anchor
					end
					assert(found, `{document} links to a missing heading: {link}`)
				end
			end
		end
	end
	print(`ok   links in {#documents} documents`)

	-- A changed case or engine makes the table stale.
	local measured = fs.readFile("docs/MEASUREMENTS.md")
	local count = 0
	for _, file in Release.files("checks/timed") do
		for name in string.gmatch(fs.readFile(`checks/timed/{file}`), 'name = "([^"]+)"') do
			assert(string.find(measured, `| {name} |`, 1, true), `docs/MEASUREMENTS.md lacks "{name}"; measure again`)
			count += 1
		end
	end
	assert(count > 0, "no timed cases found")
	for _, version in { `Luau {Toolchain.pinned("luau")},`, `Lune {string.match(_VERSION, "^%S+ (.+)$")},` } do
		assert(
			string.find(measured, version, 1, true),
			`docs/MEASUREMENTS.md was not measured on {version} measure again`
		)
	end
	print(`ok   docs/MEASUREMENTS.md covers {count} cases on the pinned versions`)
end

local function main()
	assert(#process.args == 0, "usage: lune run tools/verify.luau")
	assert(fs.isFile("rokit.toml") and fs.isDir("shared"), "run from the repository root")
	print(`ok   lune {Toolchain.requireVersion("lune")}`)
	-- The standalone Luau cannot report its version, so CI has to be held to rokit.toml.
	local workflow = fs.readFile(".github/workflows/ci.yml")
	for _, tool in { "luau", "lune" } do
		local expected = `{string.upper(tool)}_VERSION: "{Toolchain.pinned(tool)}"`
		assert(string.find(workflow, expected, 1, true), `ci.yml does not install {tool} as pinned in rokit.toml`)
	end
	for _, spec in Release.specs("tests") do
		run("lune", { "run", spec })
	end
	run("lune", { "run", "tests/loader.spec.luau", "--native" })
	run("lune", { "run", "shared/tools/tests/native_loader.spec.luau" })
	print(run("luau", { "-O2", "--codegen", "checks/standalone.luau" }).stdout)
	print(run("lune", { "run", "checks/lune.luau" }).stdout)
	print(run("lune", { "run", "checks/oversized.luau" }).stdout)
	checkDocuments()
	print("\nverification passed")
end

local ok, problem = pcall(main)
if not ok then
	print(`\nverification FAILED: {problem}`)
	process.exit(1)
end
