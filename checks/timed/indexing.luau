--!strict
--!native
--!optimize 2
-- Integer tricks where the value is a table index. Tables are indexed with doubles.
local SIZE = 1024
local tree = table.create(SIZE, 0)
for i = 1, SIZE do
	for j = i, SIZE, 1 do
		if j - bit32.band(j, -j) < i then
			tree[j] += 1
		end
	end
end

local function prefixPlain(): number
	local tree, total = tree, 0
	for index = 1, SIZE do
		local at = index
		while at > 0 do
			total += tree[at]
			at -= bit32.band(at, -at)
		end
	end
	return total
end

local function prefixWrapped(): number
	local tree, total = tree, 0
	for index = 1, SIZE do
		local at = index
		while at > 0 do
			total += tree[at]
			at = bit32.bor(at - bit32.band(at, -at), 0)
		end
	end
	return total
end

local function descendShift(): number
	local tree, total = tree, 0
	for target = 1, SIZE - 1 do
		local at, left, step = 0, target, SIZE
		while step >= 1 do
			local next = at + step
			if next <= SIZE and tree[next] < left then
				at = next
				left -= tree[next]
			end
			step = bit32.rshift(step, 1)
		end
		total += at
	end
	return total
end

local function descendHalf(): number
	local tree, total = tree, 0
	for target = 1, SIZE - 1 do
		local at, left, step = 0, target, SIZE
		while step >= 1 do
			local next = at + step
			if next <= SIZE and tree[next] < left then
				at = next
				left -= tree[next]
			end
			step *= 0.5
		end
		total += at
	end
	return total
end

return {
	{ name = "bit32.bor(at - low, 0) on a table index", before = prefixPlain, after = prefixWrapped },
	{ name = "step *= 0.5 instead of bit32.rshift(step, 1)", before = descendShift, after = descendHalf },
}
