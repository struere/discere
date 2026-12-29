--!strict
--!native
--!optimize 2
-- Wrapping sums to 32 bits. `sumOnce` wraps a three-term sum once, `everyAddition` wraps
-- each addition, so native code never leaves integer registers.
local bor, bxor, rrotate = bit32.bor, bit32.bxor, bit32.rrotate
local readu32 = buffer.readu32

local words = buffer.create(64)
for i = 0, 15 do
	buffer.writeu32(words, i * 4, bxor(i * 0x9E3779B1))
end

local function unrolledSumOnce(): number
	local a, b, c, d = 1, 2, 3, 4
	for _ = 1, 1000 do
		a = bor(a + readu32(words, 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 4) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 8) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 12) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 16) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 20) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 24) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 28) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 32) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 36) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 40) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 44) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 48) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 52) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 56) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(a + readu32(words, 60) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
	end
	return bxor(a, b, c, d)
end

local function unrolledEveryAddition(): number
	local a, b, c, d = 1, 2, 3, 4
	for _ = 1, 1000 do
		a = bor(bor(a + readu32(words, 0), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 4), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 8), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 12), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 16), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 20), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 24), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 28), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 32), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 36), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 40), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 44), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 48), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 52), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 56), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
		a = bor(bor(a + readu32(words, 60), 0) + b, 0)
		d = rrotate(bxor(d, a), 16)
		c = bor(c + d, 0)
		b = rrotate(bxor(b, c), 12)
	end
	return bxor(a, b, c, d)
end

local function loopSumOnce(): number
	local a, b, c, d = 1, 2, 3, 4
	for _ = 1, 1000 do
		for i = 0, 60, 4 do
			a = bor(a + readu32(words, i) + b, 0)
			d = rrotate(bxor(d, a), 16)
			c = bor(c + d, 0)
			b = rrotate(bxor(b, c), 12)
		end
	end
	return bxor(a, b, c, d)
end

local function loopEveryAddition(): number
	local a, b, c, d = 1, 2, 3, 4
	for _ = 1, 1000 do
		for i = 0, 60, 4 do
			a = bor(bor(a + readu32(words, i), 0) + b, 0)
			d = rrotate(bxor(d, a), 16)
			c = bor(c + d, 0)
			b = rrotate(bxor(b, c), 12)
		end
	end
	return bxor(a, b, c, d)
end

return {
	{ name = "wrap every addition, 16 rounds unrolled", before = unrolledSumOnce, after = unrolledEveryAddition },
	{ name = "wrap every addition, one round a pass", before = loopSumOnce, after = loopEveryAddition },
}
