local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")

local store = DataStoreService:GetDataStore("SniperXP_v1")
local state = {}

local function need(level)
	return math.floor(50 + 89.5 * level)
end
local function publish(player, s)
	player:SetAttribute("Level", s.level)
	player:SetAttribute("XP", s.xp)
	player:SetAttribute("XPNeed", need(s.level))
	player:SetAttribute("XPTotal", s.total)
end
local function try(fn)
	for i = 1, 3 do
		local ok, res = pcall(fn)
		if ok then return true, res end
		task.wait(i)
	end
	return false, nil
end
local function save(player)
	local s = state[player]
	if not (s and s.canSave) then return end
	try(function()
		store:SetAsync(tostring(player.UserId), {level = s.level, xp = s.xp})
	end)
end

local function give(player, amount)
	local s = state[player]
	if not s then return end
	s.xp += amount
	s.total += amount
	local before = s.level
	while s.xp >= need(s.level) do
		s.xp -= need(s.level)
		s.level += 1
	end
	publish(player, s)
	if s.level > before then player:SetAttribute("LevelUp", s.level) end
end

local function setup(player)
	local s = {level = 1, xp = 0, total = 0, canSave = false}
	state[player] = s
	publish(player, s)
	local ok, data = try(function() return store:GetAsync(tostring(player.UserId)) end)
	if not state[player] then return end
	if ok then
		s.canSave = true
		if typeof(data) == "table" and typeof(data.level) == "number" and typeof(data.xp) == "number" then
			s.level, s.xp = math.clamp(math.floor(data.level), 1, 999), math.max(0, math.floor(data.xp))
		end
		publish(player, s)
	end
	local last = player:GetAttribute("CashEarned") or 0
	player:GetAttributeChangedSignal("CashEarned"):Connect(function()
		local now = player:GetAttribute("CashEarned") or 0
		local gain = now - last
		last = now
		if gain > 0 then give(player, if gain >= 10 then 40 else 25) end
	end)
	task.spawn(function()
		while state[player] do
			task.wait(90)
			save(player)
		end
	end)
end

Players.PlayerAdded:Connect(setup)
for _, p in Players:GetPlayers() do task.spawn(setup, p) end
Players.PlayerRemoving:Connect(function(p)
	save(p)
	state[p] = nil
end)
game:BindToClose(function()
	for _, p in Players:GetPlayers() do task.spawn(save, p) end
	task.wait(2)
end)
