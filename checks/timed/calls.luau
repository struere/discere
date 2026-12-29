--!strict
--!native
--!optimize 2
-- What a call costs: builtins hidden behind `any`, and variadic wrappers.
local data = buffer.create(1024)
for i = 0, 1023 do
	buffer.writeu8(data, i, i % 256)
end

local function castBuiltin(): number
	local data, total = data, 0
	for i = 0, 9999 do
		total += (buffer :: any).readu8(data, bit32.band(i, 1023))
	end
	return total
end

local function plainBuiltin(): number
	local data, total = data, 0
	for i = 0, 9999 do
		total += buffer.readu8(data, bit32.band(i, 1023))
	end
	return total
end

local handlers: { (number, number) -> number } = {
	function(a, b)
		return a + b
	end,
	function(a, b)
		return a - b
	end,
}

local function runVariadic(handler: (...any) -> any, ...: any): any
	return handler(...)
end

local function runNamed(handler: (any, any) -> any, a: any, b: any): any
	return handler(a, b)
end

return {
	{ name = "call a builtin without an `any` cast", before = castBuiltin, after = plainBuiltin },
	{
		name = "named parameters instead of `...`",
		before = function(): number
			local total = 0
			for i = 1, 5000 do
				total += runVariadic(handlers[i % 2 + 1], i, 1)
			end
			return total
		end,
		after = function(): number
			local total = 0
			for i = 1, 5000 do
				total += runNamed(handlers[i % 2 + 1], i, 1)
			end
			return total
		end,
	},
}
