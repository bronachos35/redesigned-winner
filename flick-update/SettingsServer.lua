-- Script in ServerScriptService. Saves each player's settings and loads them on join.
-- The list below must match SettingsClient (same keys). In Studio: Game Settings > Security > Enable Studio Access to API Services.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DSS = game:GetService("DataStoreService")

-- {key, "n", min, max, step, default} | {key, "b", default} | {key, "c", options, default} | {key, "z", maxLength, default}
local SPEC = {
	{"CrosshairStyle", "c", {"Dot", "Circle", "T shape", "Cross", "Cross + dot"}, "Dot"},
	{"CrosshairColor", "c", {"White", "Green", "Cyan", "Yellow", "Orange", "Red", "Pink"}, "White"},
	{"CrosshairLength", "n", 2, 24, 1, 8},
	{"CrosshairThickness", "n", 1, 8, 1, 2},
	{"CrosshairGap", "n", 0, 20, 1, 5},
	{"CrosshairOpacity", "n", 0.1, 1, 0.05, 1},
	{"CrosshairOutline", "b", true},
	{"CrosshairScoped", "b", true},
	{"HitMarkers", "b", true},
	{"LookSens", "n", 0.1, 2, 0.05, 0.5},
	{"AimSens", "n", 0.1, 2, 0.05, 0.4},
	{"AimMode", "c", {"Hold", "Toggle"}, "Hold"},
	{"InvertLook", "b", false},
	{"AimAssist", "b", true},
	{"AimAssistStrength", "n", 0, 1, 0.05, 0.6},
	{"BtnLayout", "z", 400, ""},
	{"FireScopes", "b", true},
	{"Fov", "n", 70, 120, 1, 95},
	{"ScopeSee", "n", 0, 1, 0.05, 0.2},
	{"GunBob", "n", 0, 1, 0.05, 1},
	{"CameraShake", "n", 0, 1, 0.05, 1},
	{"ShowFps", "b", false},
	{"MasterVolume", "n", 0, 1, 0.05, 1},
	{"MusicVolume", "n", 0, 1, 0.05, 0.5},
	{"CrateVolume", "n", 0, 1, 0.05, 1},
	{"HitSound", "b", true},
	{"HitVolume", "n", 0, 1, 0.05, 1},
	{"KillSound", "b", true},
	{"KillFxSounds", "b", true},
	{"AutoSpawn", "b", false},
	{"KillEffects", "b", true},
	{"KillFeed", "b", true},
	{"KillText", "b", true},
	{"RewardText", "b", true},
	{"LevelPopups", "b", true},
}
local byKey = {}
for _, s in SPEC do byKey[s[1]] = s end

local function defaultOf(s)
	local k = s[2]
	if k == "n" then return s[6] end
	if k == "c" or k == "z" then return s[4] end
	return s[3]
end
-- returns a safe value of the right type, or nil
local function clean(s, v)
	local k = s[2]
	if k == "n" then
		if typeof(v) ~= "number" or v ~= v or math.abs(v) == math.huge then return nil end
		local x = math.clamp(math.floor((v - s[3]) / s[5] + 0.5) * s[5] + s[3], s[3], s[4])
		return math.floor(x * 1000 + 0.5) / 1000
	elseif k == "b" then
		return if typeof(v) == "boolean" then v else nil
	elseif k == "c" then
		return if typeof(v) == "string" and table.find(s[3], v) then v else nil
	elseif k == "z" then
		if typeof(v) == "string" and #v <= s[3] and not string.find(v, "[^%w%.,;=%-_ ]") then return v end
	end
	return nil
end

local remote = Instance.new("RemoteEvent")
remote.Name = "SaveSettings"
remote.Parent = RS
local store = DSS:GetDataStore("SniperSettings_v2")
local data, canSave, dirty, queued, lastMsg = {}, {}, {}, {}, {}

local function save(player)
	if not dirty[player] or not canSave[player] or not data[player] then return end
	dirty[player] = nil
	local ok, err = pcall(store.SetAsync, store, tostring(player.UserId), data[player])
	if not ok then
		dirty[player] = true
		warn("[Settings] could not save for " .. player.Name .. ": " .. tostring(err))
	end
end

local function load(player)
	local ok, result = false, nil
	for attempt = 1, 3 do
		ok, result = pcall(store.GetAsync, store, tostring(player.UserId))
		if ok or player.Parent ~= Players then break end
		task.wait(2 * attempt)
	end
	if player.Parent ~= Players then return end
	local d = {}
	for _, s in SPEC do d[s[1]] = defaultOf(s) end
	if ok and typeof(result) == "table" then
		for key, s in byKey do
			local c = clean(s, result[key])
			if c ~= nil then d[key] = c end
		end
	elseif not ok then
		warn("[Settings] could not load for " .. player.Name .. ", changes this session will not be saved: " .. tostring(result))
	end
	data[player], canSave[player] = d, ok
	for key, v in d do player:SetAttribute("Saved" .. key, v) end
	player:SetAttribute("SettingsLoaded", true)
end

remote.OnServerEvent:Connect(function(player, values)
	local now = os.clock()
	if typeof(values) ~= "table" or now - (lastMsg[player] or 0) < 0.25 then return end
	lastMsg[player] = now
	local d = data[player]
	if not d then return end
	local n = 0
	for key, v in values do
		n += 1
		if n > 80 then break end
		local s = if typeof(key) == "string" then byKey[key] else nil
		local c = if s then clean(s, v) else nil
		if c ~= nil then
			d[key] = c
			dirty[player] = true
		end
	end
	if dirty[player] and not queued[player] then
		queued[player] = true
		task.delay(6, function()
			queued[player] = nil
			save(player)
		end)
	end
end)

Players.PlayerAdded:Connect(function(p) task.spawn(load, p) end)
for _, p in Players:GetPlayers() do task.spawn(load, p) end
Players.PlayerRemoving:Connect(function(p)
	save(p)
	data[p], canSave[p], dirty[p], queued[p], lastMsg[p] = nil, nil, nil, nil, nil
end)
game:BindToClose(function()
	for _, p in Players:GetPlayers() do save(p) end
end)
