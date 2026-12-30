--!strict
--!native
--!optimize 2
-- Offsets into a buffer. In a file of its own: more code beside the cases in bytes.luau
-- changes their native timings.
local COUNT = 4096
local source = buffer.create(COUNT)
for i = 0, COUNT - 1 do
	buffer.writeu8(source, i, (i + 1) * 31 % 256)
end

-- 256 four-byte entries. As in a checksum, each word read helps to choose the next entry.
local words = buffer.create(1024)
for i = 0, 255 do
	buffer.writeu32(words, i * 4, i * 0x01010101)
end

local function offsetByMultiplying(): number
	local source, words, state = source, words, 0
	for i = 0, COUNT - 4, 4 do
		local word = bit32.bxor(state, buffer.readu32(source, i))
		state = buffer.readu32(words, bit32.extract(word, 8, 8) * 4)
	end
	return state
end

local function offsetByShifting(): number
	local source, words, state = source, words, 0
	for i = 0, COUNT - 4, 4 do
		local word = bit32.bxor(state, buffer.readu32(source, i))
		state = buffer.readu32(words, bit32.band(bit32.rshift(word, 6), 0x3FC))
	end
	return state
end

return {
	{
		name = "shift and mask a buffer offset instead of multiplying it",
		before = offsetByMultiplying,
		after = offsetByShifting,
	},
}
