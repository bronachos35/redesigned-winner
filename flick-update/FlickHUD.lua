local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TS = game:GetService("TweenService")
local lp = Players.LocalPlayer
local remotes = RS:WaitForChild("SniperRemotes")
local rgb, ud = Color3.fromRGB, UDim2.new
local YELLOW, WHITE, CYAN = rgb(255, 232, 60), rgb(255, 255, 255), rgb(90, 220, 255)

local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function text(parent, props)
	props.BackgroundTransparency, props.Font, props.TextStrokeTransparency = 1, Enum.Font.Arcade, 0
	props.TextColor3 = props.TextColor3 or WHITE
	return mk("TextLabel", props, parent)
end
local function pill(parent, anchor, pos, size)
	local f = mk("Frame", {AnchorPoint = anchor, Position = pos, Size = size, BackgroundColor3 = rgb(12, 18, 36), BackgroundTransparency = 0.1, BorderSizePixel = 0}, parent)
	mk("UIStroke", {Color = rgb(0, 0, 0), Thickness = 2}, f)
	return f
end

local gui = mk("ScreenGui", {Name = "FlickHud", ResetOnSpawn = false, DisplayOrder = 7, IgnoreGuiInset = true}, lp:WaitForChild("PlayerGui"))

local killsPill = pill(gui, Vector2.new(1, 0), ud(0.5, -86, 0, 10), UDim2.fromOffset(96, 34))
text(killsPill, {Size = UDim2.fromOffset(34, 34), Text = "*", TextSize = 26, TextColor3 = rgb(255, 150, 40)})
local killsLabel = text(killsPill, {Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -38, 1, 0), Text = "0", TextSize = 24, TextColor3 = YELLOW, TextXAlignment = Enum.TextXAlignment.Left})
local cashPill = pill(gui, Vector2.new(0, 0), ud(0.5, 86, 0, 10), UDim2.fromOffset(130, 34))
local cashLabel = text(cashPill, {Size = UDim2.fromScale(1, 1), Text = "$: 0", TextSize = 24, TextColor3 = YELLOW})

local function on(name)
	return lp:GetAttribute(name) ~= false
end
local function cash() return lp:GetAttribute("Cash") or 0 end
local function refreshCash() cashLabel.Text = "$: " .. cash() end
lp:GetAttributeChangedSignal("Cash"):Connect(refreshCash)
refreshCash()

local function bindKills()
	local stats = lp:WaitForChild("leaderstats", 30)
	local kills = stats and stats:WaitForChild("Kills", 30)
	if kills then
		killsLabel.Text = tostring(kills.Value)
		kills.Changed:Connect(function() killsLabel.Text = tostring(kills.Value) end)
	end
end
task.spawn(bindKills)

local popups = mk("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = ud(0.5, 40, 0.5, -22), Size = UDim2.fromOffset(200, 120), BackgroundTransparency = 1}, gui)
mk("UIListLayout", {HorizontalAlignment = Enum.HorizontalAlignment.Left, SortOrder = Enum.SortOrder.LayoutOrder}, popups)
local order, headUntil, lastEarned = 0, 0, lp:GetAttribute("CashEarned") or 0
local function fade(label, delay)
	task.delay(delay, function()
		TS:Create(label, TweenInfo.new(0.5), {TextTransparency = 1, TextStrokeTransparency = 1}):Play()
		task.delay(0.55, function() label:Destroy() end)
	end)
end
local function popup(lines)
	order += 1
	for i, l in lines do
		fade(text(popups, {LayoutOrder = order * 10 + i, Size = UDim2.fromOffset(200, 20), Text = l[1], TextSize = 17, TextColor3 = l[2], TextXAlignment = Enum.TextXAlignment.Left}), 1.6)
	end
end
lp:GetAttributeChangedSignal("CashEarned"):Connect(function()
	local now = lp:GetAttribute("CashEarned") or 0
	local gain = now - lastEarned
	lastEarned = now
	if gain <= 0 or not on("RewardText") then return end
	task.delay(0.1, function()
		local lines = {{"+$" .. gain, YELLOW}}
		if os.clock() < headUntil then table.insert(lines, 1, {"HEADSHOT", WHITE}) end
		popup(lines)
	end)
end)
remotes:WaitForChild("Hit").OnClientEvent:Connect(function(kind)
	if kind == "head" then headUntil = os.clock() + 0.6 end
end)

local killText = text(gui, {AnchorPoint = Vector2.new(0.5, 0), Position = ud(0.5, 0, 0.62, 0), Size = UDim2.fromOffset(300, 24), Text = "", TextSize = 20, TextColor3 = YELLOW, TextTransparency = 1, TextStrokeTransparency = 1})
local feed = mk("Frame", {AnchorPoint = Vector2.new(1, 0), Position = ud(1, -12, 0, 120), Size = UDim2.fromOffset(190, 140), BackgroundTransparency = 1}, gui)
mk("UIListLayout", {HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder}, feed)
local feedHead = text(feed, {LayoutOrder = 0, Size = UDim2.fromOffset(190, 20), Text = "Kills:", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, Visible = false})
local feedOrder, feedCount, killToken = 0, 0, 0
local function feedLine(msg, color)
	feedOrder += 1
	feedCount += 1
	feedHead.Visible = true
	local line = text(feed, {LayoutOrder = feedOrder, Size = UDim2.fromOffset(190, 18), Text = msg, TextSize = 15, TextColor3 = color, TextXAlignment = Enum.TextXAlignment.Right})
	fade(line, 4.5)
	task.delay(5.1, function()
		feedCount -= 1
		if feedCount <= 0 then feedHead.Visible = false end
	end)
end
remotes:WaitForChild("Kill").OnClientEvent:Connect(function(killer, victim, headshot)
	if killer == lp.Name then
		if headshot == true then headUntil = os.clock() + 0.6 end
		if on("KillFeed") then feedLine(tostring(victim), YELLOW) end
		if on("KillText") then
			killToken += 1
			local mine = killToken
			killText.Text = "X  " .. tostring(victim)
			killText.TextColor3, killText.TextTransparency, killText.TextStrokeTransparency = YELLOW, 0, 0
			task.delay(1.6, function()
				if killToken == mine then TS:Create(killText, TweenInfo.new(0.4), {TextTransparency = 1, TextStrokeTransparency = 1}):Play() end
			end)
		end
	elseif victim == lp.Name and on("KillText") then
		killToken += 1
		local mine = killToken
		killText.Text = "KILLED BY " .. tostring(killer)
		killText.TextColor3, killText.TextTransparency, killText.TextStrokeTransparency = rgb(255, 90, 80), 0, 0
		task.delay(2.5, function()
			if killToken == mine then TS:Create(killText, TweenInfo.new(0.4), {TextTransparency = 1, TextStrokeTransparency = 1}):Play() end
		end)
	end
end)

local xpLabel = text(gui, {AnchorPoint = Vector2.new(0.5, 0), Position = ud(0.5, 0, 0, 46), Size = UDim2.fromOffset(300, 14), Text = "", TextSize = 12, TextColor3 = CYAN})
local xpTrack = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = ud(0.5, 0, 0, 62), Size = UDim2.fromOffset(240, 6), BackgroundColor3 = rgb(12, 18, 36), BackgroundTransparency = 0.2, BorderSizePixel = 0}, gui)
mk("UIStroke", {Color = rgb(0, 0, 0), Thickness = 1}, xpTrack)
local xpFill = mk("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = CYAN, BorderSizePixel = 0}, xpTrack)
local lastTotal = lp:GetAttribute("XPTotal") or 0
local function refreshXp()
	local level, xp, need = lp:GetAttribute("Level"), lp:GetAttribute("XP"), lp:GetAttribute("XPNeed")
	if typeof(level) ~= "number" or typeof(xp) ~= "number" or typeof(need) ~= "number" then return end
	xpLabel.Text = string.format("Level %d   %d/%d XP", level, xp, need)
	TS:Create(xpFill, TweenInfo.new(0.3), {Size = UDim2.fromScale(math.clamp(xp / need, 0, 1), 1)}):Play()
end
for _, n in {"Level", "XP", "XPNeed"} do lp:GetAttributeChangedSignal(n):Connect(refreshXp) end
refreshXp()
lp:GetAttributeChangedSignal("XPTotal"):Connect(function()
	local now = lp:GetAttribute("XPTotal") or 0
	local gain = now - lastTotal
	lastTotal = now
	if gain > 0 and on("RewardText") then
		task.delay(0.15, function() popup({{"+" .. gain .. " XP", CYAN}}) end)
	end
end)
local levelText = text(gui, {AnchorPoint = Vector2.new(0.5, 0.5), Position = ud(0.5, 0, 0.3, 0), Size = UDim2.fromOffset(300, 40), Text = "", TextSize = 30, TextColor3 = YELLOW, TextTransparency = 1, TextStrokeTransparency = 1})
local levelToken = 0
lp:GetAttributeChangedSignal("LevelUp"):Connect(function()
	local lv = lp:GetAttribute("LevelUp")
	if typeof(lv) ~= "number" or not on("LevelPopups") then return end
	levelToken += 1
	local mine = levelToken
	levelText.Text = "LEVEL UP!  " .. lv
	levelText.TextTransparency, levelText.TextStrokeTransparency = 0, 0
	task.delay(2, function()
		if levelToken == mine then TS:Create(levelText, TweenInfo.new(0.5), {TextTransparency = 1, TextStrokeTransparency = 1}):Play() end
	end)
end)

local row = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = ud(0.5, 0, 0, 76), Size = UDim2.fromOffset(300, 48), BackgroundTransparency = 1}, gui)
mk("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, row)
local thumbs, slots = {}, {}
for i = 1, 6 do
	local s = mk("Frame", {LayoutOrder = i, Size = UDim2.fromOffset(40, 46), BackgroundTransparency = 1, Visible = false}, row)
	local img = mk("ImageLabel", {Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(3, 0), BackgroundColor3 = rgb(12, 18, 36), BorderSizePixel = 0}, s)
	mk("UIStroke", {Thickness = 2}, img)
	slots[i] = {frame = s, img = img, count = text(s, {Position = UDim2.fromOffset(0, 33), Size = UDim2.fromOffset(40, 13), TextSize = 13, TextColor3 = YELLOW})}
end
local function killsOf(p)
	local stats = p:FindFirstChild("leaderstats")
	local k = stats and stats:FindFirstChild("Kills")
	return if k then k.Value else 0
end
local function thumb(p)
	if not thumbs[p.UserId] then
		thumbs[p.UserId] = ""
		task.spawn(function()
			local ok, url = pcall(Players.GetUserThumbnailAsync, Players, p.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
			if ok then thumbs[p.UserId] = url end
		end)
	end
	return thumbs[p.UserId]
end
task.spawn(function()
	while task.wait(1) do
		local list = Players:GetPlayers()
		table.sort(list, function(a, b) return killsOf(a) > killsOf(b) end)
		for i, s in slots do
			local p = list[i]
			s.frame.Visible = p ~= nil
			if p then
				s.img.Image = thumb(p)
				s.count.Text = tostring(killsOf(p))
				s.img.UIStroke.Color = if p == lp then YELLOW else rgb(0, 0, 0)
			end
		end
	end
end)
