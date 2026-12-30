--!strict
--!native
--!optimize 2
-- Arithmetic, and what type annotations do for native code.
local COUNT = 3000

local function run(step: (number) -> number): () -> number
	return function(): number
		local total = 0
		for i = 1, COUNT do
			total += step(i)
		end
		return total
	end
end

local function polynomial(a, b, c)
	return a * b + c * a - b * c + a * a + b * b
end
local function polynomialTyped(a: number, b: number, c: number): number
	return a * b + c * a - b * c + a * a + b * b
end

local function dotFields(a, b)
	return a.x * b.x + a.y * b.y + a.z * b.z
end
local function dotTyped(a: vector, b: vector): number
	return a.x * b.x + a.y * b.y + a.z * b.z
end

-- Called through tables, so that none is inlined and specialized.
local numeric: { any } = { polynomial, polynomialTyped }
local spatial: { any } = { dotFields, dotTyped }
local left, right = vector.create(1, 2, 3), vector.create(4, 5, 6)
-- Read from a table: the compiler folds the components of a constant vector.
local vectors = { left, right }

return {
	{
		name = "annotate number parameters",
		before = run(function(i)
			return numeric[1](i, 2, 3)
		end),
		after = run(function(i)
			return numeric[2](i, 2, 3)
		end),
	},
	{
		name = "annotate vector parameters",
		before = run(function()
			return spatial[1](left, right)
		end),
		after = run(function()
			return spatial[2](left, right)
		end),
	},
	{
		name = "vector.dot instead of its components",
		before = run(function(i)
			local a: vector, b: vector = vectors[i % 2 + 1], vectors[1]
			return a.x * b.x + a.y * b.y + a.z * b.z
		end),
		after = run(function(i)
			local a: vector, b: vector = vectors[i % 2 + 1], vectors[1]
			return vector.dot(a, b)
		end),
	},
	{
		name = "x ^ 2 instead of math.pow(x, 2)",
		before = run(function(i)
			return math.pow(i, 2)
		end),
		after = run(function(i)
			return i ^ 2
		end),
	},
	{
		name = "x // 1 instead of math.floor(x)",
		before = run(function(i)
			return math.floor(i * 0.3)
		end),
		after = run(function(i)
			return i * 0.3 // 1
		end),
	},
	{
		name = "math.max instead of if",
		before = run(function(i)
			local value = i % 7
			return if value > 3 then value else 3
		end),
		after = run(function(i)
			return math.max(i % 7, 3)
		end),
	},
	{
		name = "math.clamp instead of math.min and math.max",
		before = run(function(i)
			return math.min(math.max(i % 9, 2), 6)
		end),
		after = run(function(i)
			return math.clamp(i % 9, 2, 6)
		end),
	},
	{
		name = "i % 8 instead of bit32.band(i, 7)",
		before = run(function(i)
			return bit32.band(i, 7)
		end),
		after = run(function(i)
			return i % 8
		end),
	},
}
