--!strict
--!native
--!optimize 2
-- Moving bytes between tables, strings and buffers.
local COUNT = 4096
local values = table.create(COUNT)
local lookup, lookupBuffer = table.create(256), buffer.create(256)
local source = buffer.create(COUNT)
for i = 1, COUNT do
	values[i] = i * 31 % 256
	buffer.writeu8(source, i - 1, i * 31 % 256)
end
for i = 0, 255 do
	lookup[i + 1] = bit32.bxor(i, 0x5A)
	buffer.writeu8(lookupBuffer, i, bit32.bxor(i, 0x5A))
end
local scratch = buffer.create(COUNT)

local function writeLoop(): number
	local values, out = values, scratch
	for i = 1, COUNT do
		buffer.writeu8(out, i - 1, values[i])
	end
	return buffer.readu32(out, 128)
end

local function writeString(): number
	buffer.writestring(scratch, 0, string.char(table.unpack(values, 1, COUNT)))
	return buffer.readu32(scratch, 128)
end

local function lookupInTable(): number
	local source, lookup, total = source, lookup, 0
	for i = 0, COUNT - 1 do
		total += lookup[buffer.readu8(source, i) + 1]
	end
	return total
end

local function lookupInBuffer(): number
	local source, lookup, total = source, lookupBuffer, 0
	for i = 0, COUNT - 1 do
		total += buffer.readu8(lookup, buffer.readu8(source, i))
	end
	return total
end

local function splitByShifts(): number
	local source, total = source, 0
	for i = 0, COUNT - 4, 4 do
		local word = buffer.readu32(source, i)
		total += bit32.band(word, 0xFF) * 3 + bit32.band(bit32.rshift(word, 8), 0xFF) * 5 + bit32.band(
			bit32.rshift(word, 16),
			0xFF
		) * 7 + bit32.rshift(word, 24)
	end
	return total
end

local function splitByReads(): number
	local source, total = source, 0
	for i = 0, COUNT - 4, 4 do
		total += buffer.readu8(source, i) * 3 + buffer.readu8(source, i + 1) * 5 + buffer.readu8(source, i + 2) * 7 + buffer.readu8(
			source,
			i + 3
		)
	end
	return total
end

return {
	{ name = "string.char and writestring instead of writeu8", before = writeLoop, after = writeString },
	{ name = "buffer lookup table instead of an array", before = lookupInTable, after = lookupInBuffer },
	{ name = "four readu8 instead of readu32 and shifts", before = splitByShifts, after = splitByReads },
}
