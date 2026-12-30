--!strict
-- Where Luau puts the string keys of a table constructor: which keys share a hash slot, and
-- so which method calls miss the fast path. Follows luaS_hash in VM/src/lstring.cpp and
-- newkey in VM/src/ltable.cpp. facts.luau compares it with real tables.
local Layout = {}

-- Keys of 32 bytes or more are hashed differently.
function Layout.hash(key: string): number
	assert(#key < 32, "only keys shorter than 32 bytes")
	local hash = #key
	for i = #key, 1, -1 do
		local mixed = bit32.lshift(hash, 5) + bit32.rshift(hash, 2) + string.byte(key, i)
		hash = bit32.bxor(hash, bit32.bor(mixed, 0))
	end
	return hash
end

-- The slots in order, each a key or false, and for each the distance to the next key of its
-- chain, 0 at the end. `keys` are in the order the constructor lists them.
function Layout.slots(keys: { string }): ({ string | false }, { number })
	local size = 1
	while size < #keys do
		size *= 2
	end
	local slots: { string | false } = table.create(size, false :: string | false)
	local nexts = table.create(size, 0)
	local function home(key: string): number
		return bit32.band(Layout.hash(key), size - 1) + 1
	end
	local free = size + 1
	for _, key in keys do
		local main = home(key)
		local holder = slots[main]
		if not holder then
			slots[main] = key
			continue
		end
		repeat
			free -= 1
		until not slots[free]
		local first = home(holder)
		if first == main then
			-- The holder is at home, so the new key goes elsewhere and joins its chain.
			slots[free] = key
			nexts[free] = if nexts[main] ~= 0 then main + nexts[main] - free else 0
			nexts[main] = free - main
		else
			-- The holder was displaced from another slot. Move it and take the slot.
			local previous = first
			while previous + nexts[previous] ~= main do
				previous += nexts[previous]
			end
			nexts[previous] = free - previous
			slots[free] = holder
			nexts[free] = if nexts[main] ~= 0 then main + nexts[main] - free else 0
			slots[main], nexts[main] = key, 0
		end
	end
	return slots, nexts
end

-- Whether `object:method()` misses the fast path when `object` was built with `keys` and
-- finds the method through __index: the method's own slot starts or continues a chain.
function Layout.isSlow(keys: { string }, method: string): boolean
	local _, nexts = Layout.slots(keys)
	return nexts[bit32.band(Layout.hash(method), #nexts - 1) + 1] ~= 0
end

return Layout
