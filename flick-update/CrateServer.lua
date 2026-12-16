local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local bridge = SS:WaitForChild("ShopBridge", 30)
local rng = Random.new()
local REFUND = 0.4

local CRATES = {
	{id = "Rifle", name = "RIFLE CRATE", price = 400, cat = "skin", tiers = {
		{"COMMON", 55, {"Desert", "Arctic"}},
		{"UNCOMMON", 25, {"Crimson", "Candy", "Toxic"}},
		{"RARE", 12, {"Midnight", "Ice", "Galaxy"}},
		{"EPIC", 6, {"Obsidian", "Gold"}},
		{"LEGENDARY", 2, {"Neon"}},
	}},
	{id = "Tracer", name = "TRACER CRATE", price = 150, cat = "tracer", tiers = {
		{"COMMON", 60, {"Red", "Cyan", "Green", "White"}},
		{"RARE", 25, {"Purple", "Pink"}},
		{"EPIC", 11, {"Gold"}},
		{"LEGENDARY", 4, {"Rainbow"}},
	}},
	{id = "KillFx", name = "KILL FX CRATE", price = 250, cat = "killfx", tiers = {
		{"COMMON", 50, {"Confetti", "Hearts"}},
		{"UNCOMMON", 30, {"Coins", "Lightning", "Frost"}},
		{"RARE", 14, {"Ghost", "Inferno"}},
		{"EPIC", 6, {"Glitch"}},
	}},
}
local byId = {}
for _, c in CRATES do byId[c.id] = c end

local names = {}
if bridge then
	local list = bridge:Invoke("catalog")
	if typeof(list) == "table" then
		for _, it in list do names[it.cat .. ":" .. it.id] = it.name end
	end
end

local function info()
	local out = {}
	for _, c in CRATES do
		local total = 0
		for _, t in c.tiers do total += t[2] end
		local tiers = {}
		for _, t in c.tiers do
			local items = {}
			for _, id in t[3] do table.insert(items, {id = id, name = names[c.cat .. ":" .. id] or id}) end
			table.insert(tiers, {name = t[1], chance = math.floor(t[2] / total * 1000 + 0.5) / 10, items = items})
		end
		table.insert(out, {id = c.id, name = c.name, price = c.price, cat = c.cat, refund = REFUND, tiers = tiers})
	end
	return out
end

local function roll(crate)
	local total = 0
	for _, t in crate.tiers do total += t[2] end
	local r = rng:NextNumber(0, total)
	for _, t in crate.tiers do
		r -= t[2]
		if r <= 0 then
			return t[1], t[3][rng:NextInteger(1, #t[3])]
		end
	end
	local last = crate.tiers[#crate.tiers]
	return last[1], last[3][1]
end

local busy, lastOpen = {}, {}
local function open(player, crateId)
	local crate = if typeof(crateId) == "string" then byId[crateId] else nil
	if not crate or not bridge then return {ok = false, msg = "Unknown crate"} end
	local now = os.clock()
	if busy[player] or now - (lastOpen[player] or 0) < 1 then return {ok = false, msg = "Slow down"} end
	busy[player] = true
	lastOpen[player] = now
	local tier, id = roll(crate)
	if not bridge:Invoke("spend", player, crate.price) then
		busy[player] = nil
		return {ok = false, msg = "Not enough cash or still loading"}
	end
	local out = {ok = true, crate = crate.id, cat = crate.cat, id = id, name = names[crate.cat .. ":" .. id] or id, tier = tier, dup = false, refund = 0}
	local ok, err = pcall(function()
		if bridge:Invoke("owns", player, crate.cat, id) then
			local price = bridge:Invoke("price", player, crate.cat, id)
			out.dup = true
			out.refund = math.floor((if typeof(price) == "number" then price else 0) * REFUND)
			if out.refund > 0 then bridge:Invoke("refund", player, out.refund) end
		else
			bridge:Invoke("grant", player, crate.cat, id)
		end
	end)
	if not ok then
		warn("CrateServer grant failed: " .. tostring(err))
		bridge:Invoke("refund", player, crate.price)
		busy[player] = nil
		return {ok = false, msg = "Could not give the item, you were refunded"}
	end
	busy[player] = nil
	return out
end

local rf = Instance.new("RemoteFunction")
rf.Name = "CrateRF"
rf.OnServerInvoke = function(player, action, crateId)
	if action == "info" then return info() end
	if action == "open" then
		local ok, res = pcall(open, player, crateId)
		if ok then return res end
		busy[player] = nil
		warn("CrateServer: " .. tostring(res))
		return {ok = false, msg = "Server error"}
	end
	return nil
end
rf.Parent = RS

Players.PlayerRemoving:Connect(function(p)
	busy[p], lastOpen[p] = nil, nil
end)
