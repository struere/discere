-- The checks on the standalone Luau, from the repository root:
--   luau -O2 --codegen checks/standalone.luau              behaviour
--   luau -O2 [--codegen] checks/standalone.luau -a times   timings, as tab-separated microseconds
if ... == "times" then
	local Timer = require("./timed/timer")
	for _, cases in
		{
			require("./timed/additions") :: any,
			require("./timed/indexing"),
			require("./timed/loops"),
			require("./timed/calls"),
			require("./timed/tables"),
			require("./timed/bytes"),
			require("./timed/offsets"),
			require("./timed/objects"),
			require("./timed/growth"),
			require("./timed/functions"),
			require("./timed/numbers"),
		}
	do
		for _, case in cases do
			local result = Timer.run(case)
			print(`{result.name}\t{result.before * 1e6}\t{result.after * 1e6}`)
		end
	end
else
	for _, fact in require("./facts") do
		fact.run(function(source)
			return assert((loadstring :: any)(source))
		end)
		print(`ok   {fact.name}`)
	end
end
