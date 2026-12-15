-- Studio plugin: adds a "Flick Update" button to the Plugins tab. Click it once to install everything.
local toolbar = plugin:CreateToolbar("Flick")
local button = toolbar:CreateButton("Flick Update", "Install or replace all Flick scripts", "")
local function install()
local CH = game:GetService("ChangeHistoryService")
local SSS, RS, SPS = game:GetService("ServerScriptService"), game:GetService("ReplicatedStorage"), game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local list = {}
local function add(name, class, where, src) table.insert(list, {name, class, where, src}) end
add("AudioSettings", "LocalScript", "SPS", [==[
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local lp = Players.LocalPlayer

local base = setmetatable({}, {__mode = "k"})
local function attr(name, default)
	local v = lp:GetAttribute(name)
	return if typeof(v) == "number" then v else default
end
local function scaleOf(s)
	local m = attr("MasterVolume", 1)
	local n = s.Name:lower()
	if n:find("crate") then return m * attr("CrateVolume", 1) end
	if s.Looped or n:find("music") then return m * attr("MusicVolume", 0.5) * 2 end
	return m
end
local function apply(s)
	if not base[s] then base[s] = s.Volume end
	s.Volume = base[s] * scaleOf(s)
end
local function watch(root)
	for _, d in root:GetDescendants() do
		if d:IsA("Sound") then apply(d) end
	end
	root.DescendantAdded:Connect(function(d)
		if d:IsA("Sound") then apply(d) end
	end)
end
watch(workspace)
watch(SoundService)
for _, n in {"MasterVolume", "MusicVolume", "CrateVolume"} do
	lp:GetAttributeChangedSignal(n):Connect(function()
		for s in base do
			if s.Parent then apply(s) end
		end
	end)
end
]==])
add("CrosshairPreview", "LocalScript", "SPS", [==[
-- LocalScript in StarterPlayerScripts. Fills the preview box on the Crosshair tab of the settings menu.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local lp = Players.LocalPlayer
local rgb, ud, fo, v2 = Color3.fromRGB, UDim2.new, UDim2.fromOffset, Vector2.new
local WHITE, BLACK, WELL = rgb(255, 255, 255), rgb(0, 0, 0), rgb(21, 20, 26)
local GREY = {rgb(65, 62, 85), rgb(103, 101, 119), rgb(47, 45, 61)}
local BACKS = {rgb(100, 156, 210), rgb(98, 132, 86), rgb(206, 200, 190), rgb(52, 56, 70), rgb(186, 160, 110)}
local dataModule = RS:WaitForChild("SettingsData", 15)
local cfgModule = RS:WaitForChild("SniperConfig", 15)
if not dataModule then return end
local Data = require(dataModule)
local Config = cfgModule and require(cfgModule)
local COLORS, DEF = Data.COLORS, Data.DEF

local function val(key)
	local v = lp:GetAttribute(key)
	return if typeof(v) == typeof(DEF[key]) then v else DEF[key]
end
local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local host
local gui = lp:WaitForChild("PlayerGui"):WaitForChild("SettingsHud", 30)
for _ = 1, 60 do
	host = gui and gui:FindFirstChild("PreviewHost", true)
	if host then break end
	task.wait(0.5)
end
if not host then return end

local function button(parent, text, pos)
	local b = mk("TextButton", {Text = "", AutoButtonColor = false, BorderSizePixel = 0, Size = fo(110, 38), Position = pos, BackgroundColor3 = GREY[1]}, parent)
	mk("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = WELL, Thickness = 2}, b)
	mk("Frame", {Size = ud(1, 0, 0, 3), BackgroundColor3 = GREY[2], BorderSizePixel = 0, ZIndex = 2}, b)
	mk("Frame", {AnchorPoint = v2(0, 1), Position = ud(0, 0, 1, 0), Size = ud(1, 0, 0, 4), BackgroundColor3 = GREY[3], BorderSizePixel = 0, ZIndex = 2}, b)
	mk("TextLabel", {BackgroundTransparency = 1, Size = ud(1, 0, 1, -2), Text = text, Font = Enum.Font.Arcade, TextSize = 16, TextColor3 = WHITE, TextStrokeTransparency = 0, ZIndex = 3}, b)
	return b
end

local pv = mk("TextButton", {Text = "", AutoButtonColor = false, BorderSizePixel = 0, Position = fo(10, 11), Size = fo(227, 276), BackgroundColor3 = BACKS[1], ClipsDescendants = true}, host)
mk("TextLabel", {BackgroundTransparency = 1, Font = Enum.Font.Montserrat, TextSize = 10, TextColor3 = rgb(225, 235, 250), Text = "Tap to change the background", Position = ud(0, 0, 1, -18), Size = ud(1, 0, 0, 14)}, pv)
local xh = mk("Frame", {AnchorPoint = v2(0.5, 0.5), Position = ud(0.5, 0, 0.5, 0), Size = fo(60, 60), BackgroundTransparency = 1}, pv)
local marker = mk("Frame", {AnchorPoint = v2(0.5, 0.5), Position = ud(0.5, 0, 0.5, 0), Size = fo(30, 30), BackgroundTransparency = 1, Visible = false}, pv)
local bars = {}
for _, p in {{-1, -1}, {1, -1}, {-1, 1}, {1, 1}} do
	table.insert(bars, mk("Frame", {AnchorPoint = v2(0.5, 0.5), Position = ud(0.5, p[1] * 7, 0.5, p[2] * 7), Size = fo(2, 8), Rotation = if p[1] * p[2] < 0 then 45 else -45, BorderSizePixel = 0}, marker))
end

local function draw()
	xh:ClearAllChildren()
	local style, c, len, th, gap = val("CrosshairStyle"), COLORS[val("CrosshairColor")] or WHITE, val("CrosshairLength"), val("CrosshairThickness"), val("CrosshairGap")
	local op, outline, mid = val("CrosshairOpacity"), val("CrosshairOutline"), val("CrosshairGap") + val("CrosshairLength") / 2
	local function box(w, h, x, y, round)
		local f = mk("Frame", {AnchorPoint = v2(0.5, 0.5), Size = fo(w, h), Position = ud(0.5, x, 0.5, y), BackgroundColor3 = c, BackgroundTransparency = if round then 1 else 1 - op, BorderSizePixel = 0}, xh)
		if round then
			mk("UICorner", {CornerRadius = UDim.new(0.5, 0)}, f)
			mk("UIStroke", {Color = c, Thickness = th, Transparency = 1 - op}, f)
		elseif outline then
			mk("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = BLACK, Thickness = 1, Transparency = 1 - op}, f)
		end
	end
	if style == "Circle" then
		box(mid * 2, mid * 2, 0, 0, true)
		return
	end
	if style ~= "Dot" then
		box(len, th, -mid, 0) box(len, th, mid, 0) box(th, len, 0, mid)
		if style ~= "T shape" then box(th, len, 0, -mid) end
	end
	if style == "Dot" or style == "Cross + dot" then box(th + 1, th + 1, 0, 0) end
end
for key in DEF do
	if string.sub(key, 1, 9) == "Crosshair" then lp:GetAttributeChangedSignal(key):Connect(draw) end
end
draw()

local bg = 1
pv.Activated:Connect(function()
	bg = bg % #BACKS + 1
	pv.BackgroundColor3 = BACKS[bg]
end)
local token = 0
local function test(kill)
	token += 1
	local mine = token
	for _, b in bars do b.BackgroundColor3 = if kill then rgb(255, 60, 50) else WHITE end
	marker.Visible = true
	task.delay(0.25, function() if token == mine then marker.Visible = false end end)
	local id = Config and Config.Sounds and (if kill then Config.Sounds.Headshot else Config.Sounds.Hit)
	if id and id ~= "" and val(if kill then "KillSound" else "HitSound") then
		local s = mk("Sound", {SoundId = id, Volume = 0.8 * val("MasterVolume") * val("HitVolume"), PlaybackSpeed = if kill then 1.5 else 1}, SoundService)
		s:Play()
		Debris:AddItem(s, 3)
	end
end
button(host, "Test hit", fo(10, 295)).Activated:Connect(function() test(false) end)
button(host, "Test kill", fo(127, 295)).Activated:Connect(function() test(true) end)
]==])
add("DeathClient", "LocalScript", "SPS", [==[
--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local deathRemote: any = ReplicatedStorage:WaitForChild("DeathInfo")
local choiceRemote: any = ReplicatedStorage:WaitForChild("RespawnChoice")
local RESPAWN_DELAY = 1
local RED = Color3.fromRGB(235, 80, 72)
local ACCENT = Color3.fromRGB(255, 200, 64)
local ON_ACCENT = Color3.fromRGB(24, 20, 8)
local gui = Instance.new("ScreenGui")
gui.Name = "DeathScreen"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 30
gui.Enabled = false
gui.Parent = playerGui
local dim = Instance.new("Frame")
dim.Size = UDim2.fromScale(1, 1)
dim.BackgroundColor3 = Color3.fromRGB(6, 4, 6)
dim.BackgroundTransparency = 1
dim.BorderSizePixel = 0
dim.Active = true
dim.Parent = gui
local function edge(anchorY: number, rotation: number)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0, anchorY)
	f.Position = UDim2.fromScale(0, anchorY)
	f.Size = UDim2.fromScale(1, 0.45)
	f.BackgroundColor3 = Color3.fromRGB(170, 12, 20)
	f.BorderSizePixel = 0
	f.BackgroundTransparency = 0
	f.Parent = dim
	local g = Instance.new("UIGradient")
	g.Rotation = rotation
	g.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1)})
	g.Parent = f
end
local content = Instance.new("Frame")
content.AnchorPoint = Vector2.new(0.5, 0.5)
content.Position = UDim2.fromScale(0.5, 0.5)
content.Size = UDim2.fromOffset(460, 280)
content.BackgroundTransparency = 1
content.Parent = dim
local scaleLimit = Instance.new("UISizeConstraint")
scaleLimit.MaxSize = Vector2.new(460, 280)
scaleLimit.Parent = content
local function label(text: string, size: number, y: number, h: number, font: Enum.Font, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Position = UDim2.new(0.5, 0, 0, y)
	l.Size = UDim2.new(1, 0, 0, h)
	l.BackgroundTransparency = 1
	l.Font = font
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.TextTransparency = 1
	l.TextStrokeTransparency = 1
	l.TextStrokeColor3 = Color3.new(0, 0, 0)
	l.TextScaled = false
	l.Parent = content
	return l
end
local title = label("ELIMINATED", 54, 0, 66, Enum.Font.GothamBold, RED)
local byLine = label("", 20, 72, 28, Enum.Font.GothamBold, Color3.fromRGB(240, 242, 246))
local detail = label("", 14, 102, 22, Enum.Font.Gotham, Color3.fromRGB(140, 146, 160))
local killsLine = label("", 13, 128, 20, Enum.Font.GothamBold, ACCENT)
local function bigButton(text: string, x: number, color: Color3, accent: Color3, textColor: Color3): TextButton
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(0.5, 0)
	b.Position = UDim2.new(x, 0, 0, 176)
	b.Size = UDim2.new(0.46, 0, 0, 52)
	b.BackgroundColor3 = color
	b.BackgroundTransparency = 1
	b.AutoButtonColor = true
	b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamBold
	b.TextSize = 16
	b.Text = text
	b.TextColor3 = textColor
	b.TextTransparency = 1
	b.Parent = content
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 2)
	c.Parent = b
	local st = Instance.new("UIStroke")
	st.Color = accent
	st.Thickness = 1
	st.Transparency = 1
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = b
	return b
end
local respawnButton = bigButton("RESPAWN", 0.25, ACCENT, ACCENT, ON_ACCENT)
local lobbyButton = bigButton("LOBBY", 0.75, Color3.fromRGB(34, 37, 46), Color3.fromRGB(110, 116, 132), Color3.fromRGB(240, 242, 246))
local barBack = Instance.new("Frame")
barBack.AnchorPoint = Vector2.new(0.5, 0)
barBack.Position = UDim2.new(0.5, 0, 0, 246)
barBack.Size = UDim2.new(0.8, 0, 0, 6)
barBack.BackgroundColor3 = Color3.fromRGB(40, 43, 52)
barBack.BorderSizePixel = 0
barBack.Visible = false
barBack.Parent = content
local barCorner = Instance.new("UICorner")
barCorner.CornerRadius = UDim.new(0, 0)
barCorner.Parent = barBack
local barFill = Instance.new("Frame")
barFill.Size = UDim2.fromScale(0, 1)
barFill.BackgroundColor3 = ACCENT
barFill.BorderSizePixel = 0
barFill.Parent = barBack
local fillCorner = Instance.new("UICorner")
fillCorner.CornerRadius = UDim.new(0, 0)
fillCorner.Parent = barFill
local colorFx: ColorCorrectionEffect? = nil
local blurFx: BlurEffect? = nil
local function effectsOn()
	if colorFx then
		return
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "DeathColor"
	cc.Parent = Lighting
	TweenService:Create(cc, TweenInfo.new(0.9), {Saturation = -0.85, Brightness = -0.12, Contrast = 0.15, TintColor = Color3.fromRGB(255, 200, 200)}):Play()
	local blur = Instance.new("BlurEffect")
	blur.Name = "DeathBlur"
	blur.Size = 0
	blur.Parent = Lighting
	TweenService:Create(blur, TweenInfo.new(0.9), {Size = 14}):Play()
	colorFx, blurFx = cc, blur
end
local function effectsOff()
	local cc, blur = colorFx, blurFx
	colorFx, blurFx = nil, nil
	if cc then
		TweenService:Create(cc, TweenInfo.new(0.4), {Saturation = 0, Brightness = 0, Contrast = 0, TintColor = Color3.new(1, 1, 1)}):Play()
		task.delay(0.5, function()
			cc:Destroy()
		end)
	end
	if blur then
		TweenService:Create(blur, TweenInfo.new(0.4), {Size = 0}):Play()
		task.delay(0.5, function()
			blur:Destroy()
		end)
	end
end
local shownAt = 0
local chosen = false
local respawnNow
local function show(killerName: string, distance: number)
	shownAt = os.clock()
	chosen = false
	gui.Enabled = true
	barBack.Visible = false
	barFill.Size = UDim2.fromScale(0, 1)
	local inMap = localPlayer:GetAttribute("InMap") == true
	local roundOver = workspace:GetAttribute("RoundState") == "Ended"
	if killerName ~= "" then
		byLine.Text = "by " .. killerName
		detail.Text = string.format("from %d studs away", math.floor(distance + 0.5))
	else
		byLine.Text = "You died"
		detail.Text = ""
	end
	local stats = localPlayer:FindFirstChild("leaderstats")
	local kills = if stats then stats:FindFirstChild("Kills") else nil
	killsLine.Text = if inMap and kills and kills:IsA("IntValue") then ("KILLS  " .. tostring(kills.Value)) else ""
	if inMap and not roundOver then
		respawnButton.Text = "RESPAWN"
		respawnButton.Position = UDim2.new(0.25, 0, 0, 176)
		lobbyButton.Visible = true
	else
		respawnButton.Text = "RESPAWN"
		respawnButton.Position = UDim2.new(0.5, 0, 0, 176)
		lobbyButton.Visible = false
	end
	respawnButton.Active = true
	lobbyButton.Active = true
	effectsOn()
	TweenService:Create(dim, TweenInfo.new(0.6), {BackgroundTransparency = 0.45}):Play()
	title.TextSize = 96
	title.TextTransparency = 1
	TweenService:Create(title, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {TextSize = 54, TextTransparency = 0}):Play()
	for i, l in {byLine, detail, killsLine} do
		task.delay(0.25 + 0.12 * i, function()
			TweenService:Create(l, TweenInfo.new(0.35), {TextTransparency = 0}):Play()
		end)
	end
	local mine = shownAt
	if localPlayer:GetAttribute("AutoSpawn") == true and lobbyButton.Visible then
		task.delay(1.2, function()
			if shownAt == mine and gui.Enabled and not chosen then
				respawnNow()
			end
		end)
	end
	task.delay(0.8, function()
		if not gui.Enabled then
			return
		end
		for _, b in {respawnButton, lobbyButton} do
			TweenService:Create(b, TweenInfo.new(0.3), {BackgroundTransparency = 0, TextTransparency = 0}):Play()
			local st = b:FindFirstChildOfClass("UIStroke")
			if st then
				TweenService:Create(st, TweenInfo.new(0.3), {Transparency = 0}):Play()
			end
		end
	end)
end
local function hide()
	if not gui.Enabled then
		return
	end
	effectsOff()
	TweenService:Create(dim, TweenInfo.new(0.3), {BackgroundTransparency = 1}):Play()
	for _, l in {title, byLine, detail, killsLine} do
		TweenService:Create(l, TweenInfo.new(0.25), {TextTransparency = 1}):Play()
	end
	for _, b in {respawnButton, lobbyButton} do
		TweenService:Create(b, TweenInfo.new(0.25), {BackgroundTransparency = 1, TextTransparency = 1}):Play()
		local st = b:FindFirstChildOfClass("UIStroke")
		if st then
			TweenService:Create(st, TweenInfo.new(0.25), {Transparency = 1}):Play()
		end
	end
	barBack.Visible = false
	local hiddenAt = os.clock()
	task.delay(0.35, function()
		if shownAt < hiddenAt then
			gui.Enabled = false
		end
	end)
end
respawnNow = function()
	if chosen or os.clock() - shownAt < 0.8 then
		return
	end
	chosen = true
	lobbyButton.Active = false
	local goingToMap = lobbyButton.Visible
	choiceRemote:FireServer(if goingToMap then "map" else "lobby")
	if goingToMap then
		respawnButton.Text = "RESPAWNING..."
		barBack.Visible = true
		TweenService:Create(barFill, TweenInfo.new(RESPAWN_DELAY, Enum.EasingStyle.Linear), {Size = UDim2.fromScale(1, 1)}):Play()
	else
		respawnButton.Text = "..."
	end
end
respawnButton.Activated:Connect(respawnNow)
lobbyButton.Activated:Connect(function()
	if chosen or os.clock() - shownAt < 0.8 then
		return
	end
	chosen = true
	respawnButton.Active = false
	lobbyButton.Text = "..."
	choiceRemote:FireServer("lobby")
end)
deathRemote.OnClientEvent:Connect(function(killerName: unknown, distance: unknown)
	show(if typeof(killerName) == "string" then killerName else "", if typeof(distance) == "number" then distance else 0)
end)
localPlayer.CharacterAdded:Connect(function()
	lobbyButton.Text = "LOBBY"
	respawnButton.Text = "RESPAWN"
	hide()
end)
]==])
add("FlickHUD", "LocalScript", "SPS", [==[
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

local row = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = ud(0.5, 0, 0, 68), Size = UDim2.fromOffset(300, 48), BackgroundTransparency = 1}, gui)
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
]==])
add("FpsPing", "LocalScript", "SPS", [==[
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local lp = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "FpsPing", false, true, 9
gui.Parent = lp:WaitForChild("PlayerGui")
local label = Instance.new("TextLabel")
label.AnchorPoint, label.Position, label.Size = Vector2.new(0, 1), UDim2.new(0, 10, 1, -8), UDim2.fromOffset(160, 36)
label.BackgroundTransparency, label.Font, label.TextSize, label.TextColor3 = 1, Enum.Font.Arcade, 14, Color3.new(1, 1, 1)
label.TextStrokeTransparency, label.TextXAlignment, label.TextYAlignment, label.Visible = 0, Enum.TextXAlignment.Left, Enum.TextYAlignment.Bottom, false
label.Parent = gui

local frames, last = 0, os.clock()
RunService.RenderStepped:Connect(function()
	frames += 1
	local now = os.clock()
	if now - last < 0.5 then return end
	local on = lp:GetAttribute("ShowFps") == true
	label.Visible = on
	if on then
		label.Text = string.format("FPS %d\nPING %d ms", frames / (now - last) + 0.5, lp:GetNetworkPing() * 1000)
	end
	frames, last = 0, now
end)
]==])
add("KillFxClient", "LocalScript", "SPS", [==[
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local localPlayer = Players.LocalPlayer
local rgb, v3, nr, cs = Color3.fromRGB, Vector3.new, NumberRange.new, ColorSequence.new
local fxFolder = Workspace:FindFirstChild("ShopFX") or Instance.new("Folder")
fxFolder.Name = "ShopFX"
fxFolder.Parent = Workspace
local function solid(p)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
end
local function anchorPart(pos, life)
	local p = Instance.new("Part")
	solid(p)
	p.Transparency = 1
	p.Size = v3(0.2, 0.2, 0.2)
	p.Position = pos
	p.Parent = fxFolder
	Debris:AddItem(p, life)
	return p
end
local function burst(pos, colors, count, speed, size, lifetime, accel, glow)
	local p = anchorPart(pos, lifetime.Max + 0.5)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.Enabled = false
	e.Texture = ""
	e.Color = colors
	e.LightEmission = glow
	e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0)})
	e.Speed = speed
	e.Lifetime = lifetime
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = accel
	e.Rotation = nr(0, 360)
	e.RotSpeed = nr(-200, 200)
	e.Parent = p
	e:Emit(count)
end
local function debrisShower(pos, count, makePart, up, life)
	local items = {}
	for i = 1, count do
		local part = makePart(i)
		solid(part)
		part.Position = pos
		part.Parent = fxFolder
		Debris:AddItem(part, life + 0.3)
		local a = math.random() * math.pi * 2
		local r = 3 + math.random() * 8
		table.insert(items, {part = part, vel = v3(math.cos(a) * r, up * (0.6 + math.random() * 0.8), math.sin(a) * r), spin = v3(math.random() * 8, math.random() * 8, math.random() * 8)})
	end
	local t0 = os.clock()
	local conn = nil
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > life then
			if conn then
				conn:Disconnect()
				conn = nil
			end
			return
		end
		for _, it in items do
			if it.part.Parent then
				local p = pos + it.vel * t + v3(0, -32 * t * t * 0.5, 0)
				it.part.CFrame = CFrame.new(p) * CFrame.Angles(it.spin.X * t, it.spin.Y * t, it.spin.Z * t)
				if t > life - 0.4 then
					it.part.Transparency = math.clamp((t - (life - 0.4)) / 0.4, 0, 1)
				end
			end
		end
	end)
end
local function ring(pos, color, grow, life)
	local r = Instance.new("Part")
	solid(r)
	r.Material = Enum.Material.Neon
	r.Color = color
	r.Transparency = 0.2
	r.Size = v3(0.2, 1, 1)
	r.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	r.Parent = fxFolder
	TweenService:Create(r, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = v3(0.2, grow, grow), Transparency = 1}):Play()
	Debris:AddItem(r, life + 0.1)
end
local function flash(pos, color, range, life)
	local p = anchorPart(pos + v3(0, 2, 0), life + 0.2)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = 4
	l.Parent = p
	TweenService:Create(l, TweenInfo.new(life), {Brightness = 0}):Play()
end
local function risingText(pos, glyph, color, count)
	for i = 1, count do
		local p = anchorPart(pos + v3((math.random() - 0.5) * 4, 1, (math.random() - 0.5) * 4), 2.2)
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(40, 40)
		gui.AlwaysOnTop = false
		gui.LightInfluence = 0
		gui.Parent = p
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBlack
		label.TextSize = 30
		label.Text = glyph
		label.TextColor3 = color
		label.Parent = gui
		task.delay(i * 0.06, function()
			if p.Parent then
				TweenService:Create(p, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = p.Position + v3(0, 9 + math.random() * 3, 0)}):Play()
				TweenService:Create(label, TweenInfo.new(1.6), {TextTransparency = 1}):Play()
			end
		end)
	end
end
local function lightningBolt(pos)
	local from = pos + v3((math.random() - 0.5) * 6, 70, (math.random() - 0.5) * 6)
	local points = {from}
	local segments = 9
	for i = 1, segments - 1 do
		local f = i / segments
		local base = from:Lerp(pos, f)
		table.insert(points, base + v3((math.random() - 0.5) * 7, 0, (math.random() - 0.5) * 7))
	end
	table.insert(points, pos)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local seg = Instance.new("Part")
		solid(seg)
		seg.Material = Enum.Material.Neon
		seg.Color = rgb(190, 215, 255)
		local len = (b - a).Magnitude
		seg.Size = v3(0.5, 0.5, len)
		seg.CFrame = CFrame.lookAt((a + b) / 2, b)
		seg.Parent = fxFolder
		TweenService:Create(seg, TweenInfo.new(0.35), {Transparency = 1, Size = v3(0.1, 0.1, len)}):Play()
		Debris:AddItem(seg, 0.4)
	end
end
local function playKillFx(id, pos)
	if id == "None" then
		return
	elseif id == "Confetti" then
		local colors = cs({
			ColorSequenceKeypoint.new(0, rgb(255, 80, 120)),
			ColorSequenceKeypoint.new(0.25, rgb(255, 220, 80)),
			ColorSequenceKeypoint.new(0.5, rgb(90, 230, 130)),
			ColorSequenceKeypoint.new(0.75, rgb(90, 170, 255)),
			ColorSequenceKeypoint.new(1, rgb(200, 110, 255)),
		})
		burst(pos + v3(0, 2, 0), colors, 70, nr(22, 42), 0.45, nr(1.2, 2), v3(0, -45, 0), 0.3)
	elseif id == "Lightning" then
		lightningBolt(pos)
		flash(pos, rgb(190, 215, 255), 40, 0.5)
		ring(pos - v3(0, 2.5, 0), rgb(190, 215, 255), 16, 0.4)
		burst(pos + v3(0, 1, 0), cs(rgb(200, 225, 255)), 24, nr(15, 30), 0.5, nr(0.3, 0.6), v3(0, -20, 0), 1)
	elseif id == "Frost" then
		ring(pos - v3(0, 2.5, 0), rgb(150, 230, 255), 18, 0.7)
		flash(pos, rgb(150, 230, 255), 22, 0.7)
		burst(pos + v3(0, 1.5, 0), cs(rgb(185, 240, 255), rgb(255, 255, 255)), 45, nr(10, 26), 0.6, nr(0.7, 1.3), v3(0, -18, 0), 0.6)
		debrisShower(pos + v3(0, 1.5, 0), 12, function()
			local s = Instance.new("Part")
			s.Size = v3(0.35, 0.9, 0.35)
			s.Material = Enum.Material.Ice
			s.Color = rgb(170, 230, 255)
			s.Transparency = 0.15
			return s
		end, 20, 1.3)
	elseif id == "Coins" then
		debrisShower(pos + v3(0, 1.5, 0), 16, function()
			local c = Instance.new("Part")
			c.Size = v3(0.15, 1, 1)
			c.Material = Enum.Material.Metal
			c.Color = rgb(255, 205, 60)
			return c
		end, 34, 1.7)
		burst(pos + v3(0, 2, 0), cs(rgb(255, 225, 100)), 20, nr(8, 20), 0.5, nr(0.6, 1), v3(0, -10, 0), 1)
	elseif id == "Inferno" then
		flash(pos, rgb(255, 140, 50), 30, 0.9)
		ring(pos - v3(0, 2.5, 0), rgb(255, 120, 30), 14, 0.5)
		local p = anchorPart(pos - v3(0, 2, 0), 2.2)
		local e = Instance.new("ParticleEmitter")
		e.Rate = 120
		e.Texture = ""
		e.Color = cs(rgb(255, 210, 80), rgb(255, 70, 20))
		e.LightEmission = 1
		e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 2.2), NumberSequenceKeypoint.new(1, 0)})
		e.Speed = nr(6, 14)
		e.Lifetime = nr(0.6, 1.1)
		e.SpreadAngle = Vector2.new(30, 30)
		e.EmissionDirection = Enum.NormalId.Top
		e.Acceleration = v3(0, 12, 0)
		e.Parent = p
		task.delay(0.8, function()
			e.Enabled = false
		end)
	elseif id == "Ghost" then
		local g = Instance.new("Part")
		solid(g)
		g.Material = Enum.Material.Neon
		g.Color = rgb(220, 235, 255)
		g.Transparency = 0.35
		g.Size = v3(2.5, 2.5, 2.5)
		g.Position = pos
		g.Parent = fxFolder
		TweenService:Create(g, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {Position = pos + v3(0, 16, 0), Size = v3(4.5, 4.5, 4.5), Transparency = 1}):Play()
		Debris:AddItem(g, 1.8)
		burst(pos + v3(0, 2, 0), cs(rgb(200, 225, 255)), 30, nr(4, 10), 1.4, nr(1, 1.6), v3(0, 8, 0), 0.8)
	elseif id == "Hearts" then
		risingText(pos, "<3", rgb(255, 90, 140), 9)
		burst(pos + v3(0, 2, 0), cs(rgb(255, 130, 170)), 20, nr(6, 16), 0.6, nr(0.8, 1.2), v3(0, 6, 0), 0.6)
	elseif id == "Glitch" then
		debrisShower(pos + v3(0, 2, 0), 14, function()
			local c = Instance.new("Part")
			c.Size = v3(0.8 + math.random(), 0.3, 0.8 + math.random())
			c.Material = Enum.Material.Neon
			c.Color = if math.random() > 0.5 then rgb(60, 255, 220) else rgb(255, 60, 200)
			return c
		end, 6, 0.6)
		flash(pos, rgb(60, 255, 220), 20, 0.5)
		ring(pos - v3(0, 2.5, 0), rgb(255, 60, 200), 12, 0.35)
	end
end
local function victimPosition(name)
	local character = nil
	local player = Players:FindFirstChild(name)
	if player and player:IsA("Player") then
		character = player.Character
	else
		character = Workspace:FindFirstChild(name)
	end
	if character then
		local root = character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			return root.Position
		end
	end
	return nil
end
task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild("SniperRemotes", 30)
	local killRemote = if remotes then remotes:WaitForChild("Kill", 10) else nil
	if killRemote and killRemote:IsA("RemoteEvent") then
		killRemote.OnClientEvent:Connect(function(killer, victim)
			if typeof(killer) ~= "string" or typeof(victim) ~= "string" then
				return
			end
			if localPlayer:GetAttribute("KillEffects") == false then
				return
			end
			local killerPlayer = Players:FindFirstChild(killer)
			if not killerPlayer or not killerPlayer:IsA("Player") then
				return
			end
			local id = killerPlayer:GetAttribute("EquipKillFx")
			if typeof(id) ~= "string" or id == "None" then
				return
			end
			local pos = victimPosition(victim)
			if pos then
				playKillFx(id, pos)
			end
		end)
	end
end)
local preview = Instance.new("BindableEvent")
preview.Name = "KillFxPreview"
preview.Parent = ReplicatedStorage
preview.Event:Connect(function(id)
	local character = localPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if typeof(id) ~= "string" or not (root and root:IsA("BasePart")) then
		return
	end
	local pos = root.Position + root.CFrame.LookVector * 14 - v3(0, 1, 0)
	playKillFx(id, pos)
end)
]==])
add("LayoutEditor", "LocalScript", "SPS", [==[
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")
local rgb, ud = Color3.fromRGB, UDim2.new

local reg, states, proxies = {}, {}, {}
local selected, dragging, editing = nil, nil, false

local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function stateOf(name)
	if not states[name] then states[name] = {dx = 0, dy = 0, scale = 1, op = 1, hide = false} end
	return states[name]
end

local function parse(str)
	states = {}
	for entry in string.gmatch(str, "[^;]+") do
		local name, rest = string.match(entry, "^([%w_]+)=(.+)$")
		local v = {}
		if rest then
			for n in string.gmatch(rest, "[^,]+") do table.insert(v, tonumber(n)) end
		end
		if name and #v >= 5 then
			states[name] = {dx = v[1], dy = v[2], scale = math.clamp(v[3], 0.5, 2), op = math.clamp(v[4], 0.1, 1), hide = v[5] == 1}
		end
	end
end
local function serialize()
	local out = {}
	for name, s in states do
		if s.dx ~= 0 or s.dy ~= 0 or s.scale ~= 1 or s.op ~= 1 or s.hide then
			table.insert(out, string.format("%s=%d,%d,%.2f,%.2f,%d", name, s.dx, s.dy, s.scale, s.op, if s.hide then 1 else 0))
		end
	end
	return table.concat(out, ";")
end

local function scan()
	for _, d in pg:GetDescendants() do
		local name = d:IsA("GuiButton") and d:GetAttribute("LayoutName")
		if name and not reg[d] then
			reg[d] = {name = name, base = d.Position, scale = mk("UIScale", {}, d)}
		end
	end
end
local function apply(b, r)
	local s = stateOf(r.name)
	b.Position = r.base + UDim2.fromOffset(if s.hide then s.dx + 6000 else s.dx, s.dy)
	r.scale.Scale = s.scale
end
local function applyAll()
	for b, r in reg do
		if b.Parent then apply(b, r) end
	end
end

local gui = mk("ScreenGui", {Name = "LayoutEditor", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Enabled = false}, pg)
local dim = mk("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0, Active = true}, gui)
for i = 1, 9 do
	mk("Frame", {Position = UDim2.fromScale(i / 10, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = rgb(255, 255, 255), BackgroundTransparency = 0.9, BorderSizePixel = 0}, dim)
end
for i = 1, 4 do
	mk("Frame", {Position = UDim2.fromScale(0, i / 5), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = rgb(255, 255, 255), BackgroundTransparency = 0.9, BorderSizePixel = 0}, dim)
end
local bar = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = ud(0.5, 0, 0, 8), Size = UDim2.fromOffset(640, 42), BackgroundColor3 = rgb(37, 35, 49), BorderSizePixel = 0}, gui)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, bar)
mk("UIScale", {Scale = 1}, bar)
mk("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, bar)
mk("UIPadding", {PaddingLeft = UDim.new(0, 6)}, bar)
local hint = mk("TextLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = ud(0.5, 0, 0, 56), Size = UDim2.fromOffset(640, 18), BackgroundTransparency = 1, Font = Enum.Font.Montserrat, TextSize = 12, TextColor3 = rgb(197, 195, 208), Text = "Drag buttons to move them. Tap one to change its size or opacity, or hide it."}, gui)
local order = 0
local function tbtn(text, w, color, fn)
	order += 1
	local b = mk("TextButton", {LayoutOrder = order, Size = UDim2.fromOffset(w, 30), BackgroundColor3 = color, BorderSizePixel = 0, Font = Enum.Font.Arcade, TextSize = 13, Text = text, TextColor3 = rgb(255, 255, 255), AutoButtonColor = true}, bar)
	mk("UICorner", {CornerRadius = UDim.new(0, 4)}, b)
	b.Activated:Connect(fn)
	return b
end
local GREY = rgb(65, 62, 85)
local info = mk("TextLabel", {LayoutOrder = 0, Size = UDim2.fromOffset(120, 30), BackgroundTransparency = 1, Font = Enum.Font.Arcade, TextSize = 12, TextColor3 = rgb(255, 255, 255), Text = "Tap a button", TextWrapped = true}, bar)

local refreshProxies
local function refreshInfo()
	local s = selected and stateOf(selected)
	info.Text = if s then string.format("%s  %d%%  op %d%%", selected, s.scale * 100 + 0.5, s.op * 100 + 0.5) else "Tap a button"
	for name, p in proxies do
		p.frame.UIStroke.Enabled = name == selected
		p.frame.BackgroundTransparency = if stateOf(name).hide then 0.8 else 0.3
	end
end
local function change(field, delta, lo, hi)
	if not selected then return end
	local s = stateOf(selected)
	s[field] = math.clamp(math.floor((s[field] + delta) * 100 + 0.5) / 100, lo, hi)
	applyAll()
	refreshProxies()
end
tbtn("-", 28, GREY, function() change("scale", -0.1, 0.5, 2) end)
tbtn("+", 28, GREY, function() change("scale", 0.1, 0.5, 2) end)
tbtn("OP-", 38, GREY, function() change("op", -0.1, 0.1, 1) end)
tbtn("OP+", 38, GREY, function() change("op", 0.1, 0.1, 1) end)
tbtn("Hide", 50, GREY, function()
	if selected then
		local s = stateOf(selected)
		s.hide = not s.hide
		applyAll()
		refreshProxies()
	end
end)
tbtn("Reset", 56, rgb(253, 125, 53), function()
	states = {}
	applyAll()
	refreshProxies()
end)
local function close()
	editing, gui.Enabled, selected, dragging = false, false, nil, nil
	lp:SetAttribute("LayoutEdit", false)
end
tbtn("X", 32, rgb(221, 31, 37), function()
	parse(tostring(lp:GetAttribute("BtnLayout") or ""))
	applyAll()
	close()
end)
tbtn("Save", 56, rgb(42, 169, 60), function()
	local str = serialize()
	lp:SetAttribute("BtnLayout", str)
	local remote = RS:FindFirstChild("SaveSettings")
	if remote then remote:FireServer({BtnLayout = str}) end
	close()
end)

function refreshProxies()
	for _, p in proxies do p.frame:Destroy() end
	proxies = {}
	for b, r in reg do
		local parent = b.Parent
		if parent and parent:IsA("GuiBase2d") then
			local s = stateOf(r.name)
			local size = Vector2.new(b.Size.X.Offset, b.Size.Y.Offset) * s.scale
			local ps = parent.AbsoluteSize
			local p0 = parent.AbsolutePosition
			local px = p0.X + r.base.X.Scale * ps.X + r.base.X.Offset + s.dx
			local py = p0.Y + r.base.Y.Scale * ps.Y + r.base.Y.Offset + s.dy
			local cx, cy = px + (0.5 - b.AnchorPoint.X) * size.X, py + (0.5 - b.AnchorPoint.Y) * size.Y
			local f = mk("TextButton", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = rgb(28, 27, 37), Font = Enum.Font.Arcade, TextSize = 13, Text = r.name, TextColor3 = rgb(255, 255, 255), AutoButtonColor = false, BorderSizePixel = 0}, gui)
			mk("UICorner", {CornerRadius = UDim.new(0.5, 0)}, f)
			mk("UIStroke", {Color = rgb(253, 219, 63), Thickness = 3, Enabled = false}, f)
			f.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
					selected = r.name
					dragging = {input = input, start = input.Position, dx = s.dx, dy = s.dy, state = s}
					refreshInfo()
				end
			end)
			proxies[r.name] = {frame = f}
		end
	end
	refreshInfo()
end

UIS.InputChanged:Connect(function(input)
	if not dragging then return end
	if input == dragging.input or (dragging.input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
		local d = input.Position - dragging.start
		dragging.state.dx, dragging.state.dy = math.floor(dragging.dx + d.X), math.floor(dragging.dy + d.Y)
		local name = selected
		local p = name and proxies[name]
		if p then
			local startPos = p.frame.Position
			p.frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + (dragging.state.dx - (dragging.lastDx or dragging.dx)), startPos.Y.Scale, startPos.Y.Offset + (dragging.state.dy - (dragging.lastDy or dragging.dy)))
			dragging.lastDx, dragging.lastDy = dragging.state.dx, dragging.state.dy
		end
	end
end)
UIS.InputEnded:Connect(function(input)
	if dragging and input == dragging.input then
		dragging = nil
		applyAll()
		refreshProxies()
	end
end)

lp:GetAttributeChangedSignal("LayoutEdit"):Connect(function()
	if lp:GetAttribute("LayoutEdit") == true and not editing then
		editing = true
		scan()
		applyAll()
		gui.Enabled = true
		refreshProxies()
	end
end)
lp:GetAttributeChangedSignal("BtnLayout"):Connect(function()
	if not editing then
		parse(tostring(lp:GetAttribute("BtnLayout") or ""))
		applyAll()
	end
end)

local lastScan = 0
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	if now - lastScan > 2 then
		lastScan = now
		local before = next(reg)
		scan()
		if before == nil and next(reg) ~= nil then
			parse(tostring(lp:GetAttribute("BtnLayout") or ""))
		end
		applyAll()
	end
	for b, r in reg do
		if b.Parent then
			local op = stateOf(r.name).op
			b.BackgroundTransparency = 1 - (if b:GetAttribute("Faded") == true then 0.2 else 0.65) * op
			b.TextTransparency = 1 - op
			local st = b:FindFirstChildOfClass("UIStroke")
			if st then st.Transparency = 1 - 0.5 * op end
		end
	end
end)
]==])
add("LookControl", "LocalScript", "SPS", [==[
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local lp, ws = Players.LocalPlayer, workspace

local function attr(name, default)
	local v = lp:GetAttribute(name)
	return if typeof(v) == typeof(default) then v else default
end
local function angles(cf)
	local l = cf.LookVector
	return math.atan2(-l.X, -l.Z), math.asin(math.clamp(l.Y, -1, 1))
end
local function wrap(a)
	return (a + math.pi) % (2 * math.pi) - math.pi
end

-- nearest enemy to the screen centre: returns a world point and how close it is (0 = far, 1 = dead centre)
local function nearestEnemy(cam)
	local size, best, bestPoint = cam.ViewportSize, 0, nil
	local radius = size.Y * 0.2
	for _, p in Players:GetPlayers() do
		local char = p ~= lp and p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local head = char and char:FindFirstChild("Head")
		if hum and head and hum.Health > 0 then
			local v, onScreen = cam:WorldToViewportPoint(head.Position)
			if onScreen and v.Z > 3 then
				local d = (Vector2.new(v.X, v.Y) - size / 2).Magnitude
				local closeness = 1 - d / radius
				if closeness > best then best, bestPoint = closeness, head.Position end
			end
		end
	end
	return bestPoint, best
end

local prevYaw, prevPitch, ready = 0, 0, false

RunService:BindToRenderStep("LookControlIn", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local cam = ws.CurrentCamera
	UIS.MouseDeltaSensitivity = 1
	if not cam then return end
	local yaw, pitch = angles(cam.CFrame)
	if not ready then
		prevYaw, prevPitch, ready = yaw, pitch, true
		return
	end
	local dYaw, dPitch = wrap(yaw - prevYaw), pitch - prevPitch
	if math.abs(dYaw) > 1 or math.abs(dPitch) > 1 then
		prevYaw, prevPitch = yaw, pitch
		return
	end
	local char = lp.Character
	local aiming = char ~= nil and char:GetAttribute("Aiming") == true
	local factor = attr("LookSens", 0.5) * 2
	if aiming then
		factor = attr("AimSens", 0.4) * 2.5 * math.clamp(cam.FieldOfView / 70, 0.1, 1)
	end
	local moving = math.abs(dYaw) + math.abs(dPitch) > 1e-4
	local pullYaw, pullPitch = 0, 0
	local touchLike = UIS.TouchEnabled or UIS.GamepadEnabled
	if touchLike and attr("AimAssist", true) and lp:GetAttribute("InMap") == true then
		local point, closeness = nearestEnemy(cam)
		if point and closeness > 0 then
			local strength = attr("AimAssistStrength", 0.6)
			factor *= 1 - 0.5 * strength * closeness
			if moving then
				local want = (point - cam.CFrame.Position).Unit
				local wYaw, wPitch = angles(CFrame.lookAt(Vector3.zero, want))
				local k = math.min(1, dt * 4 * strength * closeness)
				pullYaw, pullPitch = wrap(wYaw - yaw) * k * 0.5, (wPitch - pitch) * k * 0.5
			end
		end
	end
	local newYaw = prevYaw + dYaw * factor + pullYaw
	local newPitch = math.clamp(prevPitch + dPitch * factor * (if attr("InvertLook", false) then -1 else 1) + pullPitch, -1.45, 1.45)
	cam.CFrame = CFrame.new(cam.CFrame.Position) * CFrame.fromEulerAnglesYXZ(newPitch, newYaw, 0)
end)

RunService:BindToRenderStep("LookControlOut", Enum.RenderPriority.Camera.Value + 6, function()
	local cam = ws.CurrentCamera
	if cam then prevYaw, prevPitch = angles(cam.CFrame) end
end)
]==])
add("MoveClient", "LocalScript", "SPS", [==[
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local lp, ws = Players.LocalPlayer, workspace
local poseEvent = RS:WaitForChild("PoseEvent")
local rgb = Color3.fromRGB

local SLIDE_COOLDOWN = 1.5
local AIR_JUMPS = 1 -- set to 0 to turn the double jump off

local function attr(name, default)
	local v = lp:GetAttribute(name)
	return if typeof(v) == typeof(default) then v else default
end
local function parts()
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return char, hum, root end
end

-- slide -------------------------------------------------------------
local slideReady, slideA, slideDir = 0, 0, Vector3.zero
local function trySlide()
	local _, hum = parts()
	local now = os.clock()
	if not hum or now < slideReady or hum.MoveDirection.Magnitude < 0.1 or hum.FloorMaterial == Enum.Material.Air then return end
	slideReady = now + SLIDE_COOLDOWN
	poseEvent:FireServer("Slide")
end

local pads = Instance.new("ScreenGui")
pads.Name, pads.ResetOnSpawn, pads.DisplayOrder = "MovePads", false, 6
pads.Parent = lp:WaitForChild("PlayerGui")
local slideBtn = Instance.new("TextButton")
slideBtn.AnchorPoint, slideBtn.Position, slideBtn.Size = Vector2.new(1, 1), UDim2.new(0, 110, 0.5, -72), UDim2.fromOffset(64, 64)
slideBtn.BackgroundColor3, slideBtn.BackgroundTransparency, slideBtn.BorderSizePixel = rgb(18, 20, 26), 0.35, 0
slideBtn.Font, slideBtn.TextSize, slideBtn.Text, slideBtn.TextColor3, slideBtn.AutoButtonColor = Enum.Font.Arcade, 14, "SLIDE", rgb(255, 255, 255), false
slideBtn.Visible = false
slideBtn:SetAttribute("LayoutName", "SLIDE")
Instance.new("UICorner", slideBtn).CornerRadius = UDim.new(0.5, 0)
local bs = Instance.new("UIStroke", slideBtn)
bs.ApplyStrokeMode, bs.Color, bs.Transparency, bs.Thickness = Enum.ApplyStrokeMode.Border, rgb(255, 255, 255), 0.5, 2
slideBtn.Parent = pads
slideBtn.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then trySlide() end
end)

RunService:BindToRenderStep("SlideMove", Enum.RenderPriority.Input.Value + 1, function()
	local char, hum, root = parts()
	if not char or char:GetAttribute("Sliding") ~= true then
		slideDir = Vector3.zero
		return
	end
	if slideDir == Vector3.zero then
		local v = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
		slideDir = if v.Magnitude > 1 then v.Unit else Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	end
	hum:Move(slideDir, false)
end)

-- double jump ---------------------------------------------------------
local airJumps, jumpedAt, fovPunch = 0, 0, 0
local landKick, landVel, fall = 0, 0, 0
local ring
local function airJump()
	local _, hum, root = parts()
	if not hum or airJumps >= AIR_JUMPS or attr("DoubleJump", true) == false or hum.JumpHeight < 1 then return end
	local now = os.clock()
	local s = hum:GetState()
	if hum.FloorMaterial ~= Enum.Material.Air or now - jumpedAt < 0.22 or not (s == Enum.HumanoidStateType.Freefall or s == Enum.HumanoidStateType.Jumping) then return end
	airJumps += 1
	jumpedAt = now
	local v = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(v.X, math.sqrt(2 * ws.Gravity * hum.JumpHeight) * 0.92, v.Z)
	hum:ChangeState(Enum.HumanoidStateType.Jumping)
	fovPunch = 6
	if ring then ring:Emit(14) end
end
UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
		airJump()
	elseif input.KeyCode == Enum.KeyCode.C then
		trySlide()
	end
end)
if UIS.TouchEnabled and not UIS.KeyboardEnabled then
	UIS.JumpRequest:Connect(airJump)
end

-- dust for everybody (slide) and a burst for the local double jump ------
local dust = setmetatable({}, {__mode = "k"})
local function emitter(root, rate, life)
	local at = Instance.new("Attachment")
	at.Position = Vector3.new(0, -2.8, 0)
	at.Parent = root
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = "rbxasset://textures/particles/smoke_main.dds", rate, life, NumberRange.new(4, 8), Vector2.new(40, 40)
	e.Color, e.LightEmission, e.Drag = ColorSequence.new(rgb(205, 200, 190)), 0, 3
	e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.4)})
	e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1)})
	e.Enabled = rate > 0
	e.Parent = at
	return e
end
local function watchChar(char)
	char:GetAttributeChangedSignal("Sliding"):Connect(function()
		local root = char:FindFirstChild("HumanoidRootPart")
		if not root then return end
		if char:GetAttribute("Sliding") == true and not dust[char] then
			dust[char] = emitter(root, 40, NumberRange.new(0.4, 0.8))
		end
		if dust[char] then dust[char].Enabled = char:GetAttribute("Sliding") == true end
	end)
end
local function watchPlayer(p)
	if p.Character then watchChar(p.Character) end
	p.CharacterAdded:Connect(watchChar)
end
for _, p in Players:GetPlayers() do watchPlayer(p) end
Players.PlayerAdded:Connect(watchPlayer)

local function hookLocal(char)
	airJumps, slideDir, ring = 0, Vector3.zero, nil
	local hum, root = char:WaitForChild("Humanoid", 10), char:WaitForChild("HumanoidRootPart", 10)
	if not (hum and root) then return end
	ring = emitter(root, 0, NumberRange.new(0.3, 0.5))
	ring.Speed, ring.SpreadAngle = NumberRange.new(8, 12), Vector2.new(180, 180)
	hum.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running then
			airJumps = 0
			if new == Enum.HumanoidStateType.Landed then
				landVel -= (0.8 + math.clamp(fall / 50, 0, 1) * 5)
				fall = 0
			end
		elseif new == Enum.HumanoidStateType.Jumping then
			jumpedAt = os.clock()
		end
	end)
end
if lp.Character then task.spawn(hookLocal, lp.Character) end
lp.CharacterAdded:Connect(hookLocal)

-- camera feel -----------------------------------------------------------
local phase, roll = 0, 0
RunService:BindToRenderStep("MoveCam", Enum.RenderPriority.Camera.Value + 3, function(dt)
	local cam = ws.CurrentCamera
	local char, hum, root = parts()
	dt = math.min(dt, 1 / 20)
	local sliding = char ~= nil and char:GetAttribute("Sliding") == true
	slideA += ((if sliding then 1 else 0) - slideA) * (1 - math.exp(-dt * 9))
	fovPunch -= fovPunch * (1 - math.exp(-dt * 7))
	lp:SetAttribute("FovExtra", slideA * 9 + fovPunch)
	slideBtn.Visible = UIS.TouchEnabled and char ~= nil and lp:GetAttribute("InMap") == true
	if not (cam and char and hum and root) or lp:GetAttribute("InMap") ~= true then return end
	local vel = root.AssemblyLinearVelocity
	fall = math.max(fall, -vel.Y)
	local flat = Vector3.new(vel.X, 0, vel.Z)
	local rel = cam.CFrame:VectorToObjectSpace(flat)
	local calm = 1 - 0.85 * attr("ScopeAlpha", 0)
	local grounded = hum.FloorMaterial ~= Enum.Material.Air
	roll += ((-math.clamp(rel.X / 20, -1, 1) * math.rad(1.6) - slideA * math.rad(4)) * calm - roll) * (1 - math.exp(-dt * 8))
	local amp = if grounded then math.min(flat.Magnitude / 20, 1.2) * calm * attr("GunBob", 1) else 0
	phase += dt * math.min(flat.Magnitude, 30) * 0.3
	landVel += (-130 * landKick - 13 * landVel) * dt
	landKick += landVel * dt
	local bx, by = math.cos(phase) * 0.018 * amp, math.abs(math.sin(phase)) * 0.03 * amp
	cam.CFrame = (cam.CFrame + Vector3.new(0, by + landKick * 0.35 * attr("CameraShake", 1) - 1.25 * slideA, 0))
		* CFrame.new(bx, 0, 0) * CFrame.Angles(0, 0, roll)
end)
]==])
add("ReloadHud", "LocalScript", "SPS", [==[
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local lp = Players.LocalPlayer
local rgb = Color3.fromRGB

local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end

local gui = mk("ScreenGui", {Name = "ReloadHud", ResetOnSpawn = false, DisplayOrder = 8, IgnoreGuiInset = true}, lp:WaitForChild("PlayerGui"))
local track = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.567), Size = UDim2.fromScale(0.052, 0.017), BackgroundColor3 = rgb(40, 46, 60), BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false}, gui)
mk("UISizeConstraint", {MinSize = Vector2.new(40, 6)}, track)
mk("UIStroke", {Color = rgb(190, 195, 205), Thickness = 1, Transparency = 0.2}, track)
local fill = mk("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = rgb(255, 255, 255), BorderSizePixel = 0}, track)

RunService.RenderStepped:Connect(function()
	local p = lp:GetAttribute("ReloadP")
	local on = typeof(p) == "number" and p >= 0 and p < 1
	track.Visible = on
	if on then
		fill.Size = UDim2.fromScale(math.clamp((p - 0.3) / 0.7, 0, 1), 1)
	end
end)
]==])
add("SettingsClient", "LocalScript", "SPS", [==[
-- LocalScript in StarterPlayerScripts. Flick-style settings menu (Crosshair / Controls / Video / Sound / Game).
-- Every value is a player attribute named like its key; other scripts read them. SettingsServer saves them.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local lp = Players.LocalPlayer
local rgb, ud, fo, v2 = Color3.fromRGB, UDim2.new, UDim2.fromOffset, Vector2.new
local BG, PANEL, CARD, WELL, INK = rgb(20, 19, 25), rgb(37, 35, 49), rgb(28, 27, 37), rgb(21, 20, 26), rgb(19, 18, 24)
local GREY, BLUE = {rgb(65, 62, 85), rgb(103, 101, 119), rgb(47, 45, 61)}, {rgb(38, 131, 221), rgb(79, 156, 227), rgb(27, 92, 151)}
local RED, GREEN = {rgb(221, 31, 37), rgb(226, 73, 79), rgb(153, 25, 28)}, {rgb(42, 169, 60), rgb(82, 188, 98), rgb(31, 117, 43)}
local DESC, WHITE, BLACK = rgb(197, 195, 208), rgb(255, 255, 255), rgb(0, 0, 0)
local dataModule = RS:WaitForChild("SettingsData", 15)
if not dataModule then warn("[Settings] add the ModuleScript SettingsData to ReplicatedStorage") return end
local Data = require(dataModule)
local TABS, COLORS, DEF, defaultOf = Data.TABS, Data.COLORS, Data.DEF, Data.defaultOf

local function val(key)
	local v = lp:GetAttribute(key)
	return if typeof(v) == typeof(DEF[key]) then v else DEF[key]
end

local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function txt(parent, props)
	props.BackgroundTransparency, props.Font, props.TextStrokeTransparency = 1, Enum.Font.Arcade, 0
	props.TextColor3, props.TextSize = props.TextColor3 or WHITE, props.TextSize or 16
	return mk("TextLabel", props, parent)
end
local function button(parent, text, pal, size, pos, anchor)
	local b = mk("TextButton", {Text = "", AutoButtonColor = false, BorderSizePixel = 0, Size = size, Position = pos, AnchorPoint = anchor or v2(0, 0), BackgroundColor3 = pal[1]}, parent)
	mk("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = WELL, Thickness = 2}, b)
	local top = mk("Frame", {Size = ud(1, 0, 0, 3), BackgroundColor3 = pal[2], BorderSizePixel = 0, ZIndex = 2}, b)
	local bot = mk("Frame", {AnchorPoint = v2(0, 1), Position = ud(0, 0, 1, 0), Size = ud(1, 0, 0, 4), BackgroundColor3 = pal[3], BorderSizePixel = 0, ZIndex = 2}, b)
	local lab = txt(b, {Text = text, Size = ud(1, 0, 1, -2), ZIndex = 3})
	return b, lab, function(p) b.BackgroundColor3, top.BackgroundColor3, bot.BackgroundColor3 = p[1], p[2], p[3] end
end

-- state -----------------------------------------------------------------------
local touched, refreshers, drag = {}, {}, nil
local pending = false
local function commit()
	if pending then return end
	pending = true
	task.delay(0.7, function()
		pending = false
		local t0 = os.clock()
		while lp:GetAttribute("SettingsLoaded") ~= true and os.clock() - t0 < 25 do task.wait(0.5) end
		local remote = RS:FindFirstChild("SaveSettings")
		if not remote then return end
		local values = {}
		for key in touched do values[key] = lp:GetAttribute(key) end
		remote:FireServer(values)
	end)
end
local function put(key, v)
	touched[key] = true
	lp:SetAttribute(key, v)
	commit()
end
local function refresh()
	for _, f in refreshers do f() end
end

-- ui shell ---------------------------------------------------------------------
local pg = lp:WaitForChild("PlayerGui")
local btnGui = mk("ScreenGui", {Name = "SettingsButton", ResetOnSpawn = false, DisplayOrder = 20}, pg)
local openBtn = mk("TextButton", {Text = "SETTINGS", Font = Enum.Font.Arcade, TextSize = 18, TextColor3 = rgb(8, 12, 26), AutoButtonColor = false, BorderSizePixel = 0, Position = ud(0, 14, 0, 22), Size = fo(100, 34), BackgroundColor3 = rgb(90, 220, 255)}, btnGui)
mk("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 2, Color = BLACK}, openBtn)
local gui = mk("ScreenGui", {Name = "SettingsHud", ResetOnSpawn = false, DisplayOrder = 21, IgnoreGuiInset = true}, pg)
local shell = mk("Frame", {Size = ud(1, 0, 1, 0), BackgroundColor3 = BG, BorderSizePixel = 0, Visible = false, Active = true}, gui)
local root = mk("Frame", {AnchorPoint = v2(0.5, 0.5), Position = ud(0.5, 0, 0.5, 0), Size = fo(926, 428), BackgroundTransparency = 1}, shell)
local uiScale = mk("UIScale", {}, root)
local function fit()
	local s = gui.AbsoluteSize
	uiScale.Scale = math.max(0.3, math.min(s.X / 926, s.Y / 428))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()
local panel = mk("Frame", {Position = fo(55, 61), Size = fo(815, 363), BackgroundColor3 = PANEL, BorderSizePixel = 0}, root)
local status = txt(root, {Text = "", TextSize = 8, TextColor3 = rgb(255, 150, 120), Position = fo(55, 424), Size = fo(400, 4), TextXAlignment = Enum.TextXAlignment.Left})

local function setOpen(on)
	shell.Visible = on
	if on then
		lp:SetAttribute("OpenPanel", "Settings")
		refresh()
	elseif lp:GetAttribute("OpenPanel") == "Settings" then
		lp:SetAttribute("OpenPanel", "")
	end
end
openBtn.Activated:Connect(function() setOpen(not shell.Visible) end)
lp:GetAttributeChangedSignal("OpenPanel"):Connect(function()
	if lp:GetAttribute("OpenPanel") ~= "Settings" then shell.Visible = false end
end)

-- rows ---------------------------------------------------------------------------
local function fmt(it, v)
	if it[4] == "p" then return math.floor(v * 100 + 0.5) .. "%" end
	if it[4] == "d" then return string.format("%.2f", v) end
	return tostring(math.floor(v + 0.5))
end
local function slider(c, it, scroll)
	local box = mk("Frame", {AnchorPoint = v2(1, 0.5), Position = ud(1, -8, 0.5, 0), Size = fo(67, 38), BackgroundColor3 = INK, BorderSizePixel = 0}, c)
	local vt = txt(box, {Size = ud(1, 0, 1, 0)})
	local track = mk("Frame", {AnchorPoint = v2(1, 0.5), Position = ud(1, -86, 0.5, 0), Size = fo(126, 5), BackgroundColor3 = INK, BorderSizePixel = 0}, c)
	local fill = mk("Frame", {Size = ud(0.5, 0, 1, 0), BackgroundColor3 = BLUE[1], BorderSizePixel = 0}, track)
	local knob = mk("Frame", {AnchorPoint = v2(0.5, 0.5), Position = ud(0.5, 0, 0.5, 0), Size = fo(15, 15), BackgroundColor3 = WHITE, BorderSizePixel = 0}, track)
	local hit = mk("TextButton", {Text = "", BackgroundTransparency = 1, Position = fo(-8, -14), Size = ud(1, 16, 1, 28)}, track)
	table.insert(refreshers, function()
		local v = val(it[1])
		local a = math.clamp((v - it[5]) / (it[6] - it[5]), 0, 1)
		fill.Size, knob.Position, vt.Text = ud(a, 0, 1, 0), ud(a, 0, 0.5, 0), fmt(it, v)
	end)
	local function at(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local v = math.floor((it[5] + a * (it[6] - it[5])) / it[7] + 0.5) * it[7]
		put(it[1], math.clamp(math.floor(v * 1000 + 0.5) / 1000, it[5], it[6]))
	end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag = {input = i, at = at, scroll = scroll}
			if scroll then scroll.ScrollingEnabled = false end
			at(i.Position.X)
		end
	end)
end
local function toggle(c, it)
	local b, lab, paint = button(c, "", GREY, fo(142, 33), ud(1, -8, 0.5, 0), v2(1, 0.5))
	table.insert(refreshers, function()
		local on = val(it[1])
		lab.Text = if on then "On" else "Off"
		paint(if on then BLUE else GREY)
	end)
	b.Activated:Connect(function() put(it[1], not val(it[1])) end)
end
local function cycle(c, it)
	local b, lab, paint = button(c, "", BLUE, fo(142, 33), ud(1, -8, 0.5, 0), v2(1, 0.5))
	table.insert(refreshers, function() lab.Text = val(it[1]) end)
	b.Activated:Connect(function()
		local i = table.find(it[5], val(it[1])) or 1
		put(it[1], it[5][i % #it[5] + 1])
	end)
end
local function swatches(c, it)
	local list = {}
	for i, name in it[5] do
		local b = mk("TextButton", {Text = "", AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = COLORS[name], AnchorPoint = v2(1, 0.5), Position = ud(1, -8 - (#it[5] - i) * 29, 0.5, 0), Size = fo(23, 23)}, c)
		local st = mk("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = WHITE, Thickness = 2, Enabled = false}, b)
		b.Activated:Connect(function() put(it[1], name) end)
		list[name] = {b, st}
	end
	table.insert(refreshers, function()
		for name, p in list do
			local on = val(it[1]) == name
			p[1].Size, p[2].Enabled = if on then fo(29, 29) else fo(23, 23), on
		end
	end)
end
local function editLayout(c)
	local b = button(c, "Edit layout", GREEN, fo(142, 33), ud(1, -8, 0.5, 0), v2(1, 0.5))
	b.Activated:Connect(function()
		setOpen(false)
		lp:SetAttribute("LayoutEdit", true)
	end)
end
local KIND = {n = slider, d = slider, p = slider, b = toggle, c = cycle, s = swatches, e = editLayout}
local order = 0
local function card(parent, it, w, scroll)
	order += 1
	local c = mk("Frame", {LayoutOrder = order, Size = fo(w, 66), BackgroundColor3 = CARD, BorderSizePixel = 0}, parent)
	mk("UIStroke", {Color = WELL, Thickness = 2}, c)
	txt(c, {Text = it[2], Position = fo(10, 8), Size = fo(190, 18), TextXAlignment = Enum.TextXAlignment.Left})
	mk("TextLabel", {BackgroundTransparency = 1, Font = Enum.Font.Montserrat, TextSize = 10, TextColor3 = DESC, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = it[3], Position = fo(10, 29), Size = fo(if w > 450 then 300 else 150, 34)}, c)
	KIND[it[4]](c, it, scroll)
	return c
end

-- tabs -----------------------------------------------------------------------------
local pages, tabButtons, activeTab = {}, {}, 1
local function resetTab()
	for _, it in TABS[activeTab][2] do put(it[1], defaultOf(it)) end
	refresh()
end
local function resetCell(parent)
	order += 1
	local cell = mk("Frame", {LayoutOrder = order, BackgroundTransparency = 1, Size = fo(384, 66)}, parent)
	local b = button(cell, "Reset this tab", GREY, fo(160, 32), ud(1, -3, 0.5, 0), v2(1, 0.5))
	b.Activated:Connect(resetTab)
	return cell
end
local function select(i)
	activeTab = i
	for k, p in pages do
		p.Visible = k == i
		tabButtons[k][3](if k == i then BLUE else GREY)
	end
end
for i, tab in TABS do
	local tb, _, paint = button(root, tab[1], GREY, fo(96, 38), fo(219 + (i - 1) * 102, 10))
	tabButtons[i] = {tb, nil, paint}
	tb.Activated:Connect(function() select(i) end)
	local page = mk("Frame", {BackgroundTransparency = 1, Size = ud(1, 0, 1, 0), Visible = false}, panel)
	pages[i] = page
	if i == 1 then
		local left = mk("Frame", {Name = "PreviewHost", Position = fo(10, 9), Size = fo(249, 345), BackgroundColor3 = CARD, BorderSizePixel = 0}, page)
		mk("UIStroke", {Color = WELL, Thickness = 2}, left)
		local scroll = mk("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, Position = fo(265, 12), Size = fo(540, 339), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = GREY[2]}, page)
		mk("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, scroll)
		for _, it in tab[2] do card(scroll, it, 525, scroll) end
		resetCell(scroll).Size = fo(525, 66)
	else
		local grid = mk("Frame", {BackgroundTransparency = 1, Position = fo(22, 6), Size = fo(771, 350)}, page)
		mk("UIGridLayout", {CellSize = fo(384, 66), CellPadding = fo(3, 5), FillDirectionMaxCells = 2, SortOrder = Enum.SortOrder.LayoutOrder}, grid)
		for _, it in tab[2] do card(grid, it, 384) end
		resetCell(grid)
	end
end
local exitBtn = button(root, "Exit", RED, fo(81, 38), fo(790, 10))
exitBtn.Activated:Connect(function() setOpen(false) end)

-- slider dragging (one handler for all sliders) ----------------------------------
UIS.InputChanged:Connect(function(i)
	if drag and (i == drag.input or (drag.input.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement)) then
		drag.at(i.Position.X)
	end
end)
UIS.InputEnded:Connect(function(i)
	if drag and (i == drag.input or i.UserInputType == drag.input.UserInputType) then
		if drag.scroll then drag.scroll.ScrollingEnabled = true end
		drag = nil
	end
end)

-- load saved values (also the ones the server published before this script started) ---
for _, tab in TABS do
	for _, it in tab[2] do
		local key, def = it[1], defaultOf(it)
		local sv = lp:GetAttribute("Saved" .. key)
		lp:SetAttribute(key, if typeof(sv) == typeof(def) then sv else def)
		lp:GetAttributeChangedSignal("Saved" .. key):Connect(function()
			local s = lp:GetAttribute("Saved" .. key)
			if not touched[key] and typeof(s) == typeof(def) then lp:SetAttribute(key, s) end
		end)
		lp:GetAttributeChangedSignal(key):Connect(refresh)
	end
end
select(1)
refresh()
task.spawn(function()
	if not RS:WaitForChild("SaveSettings", 20) then status.Text = "Settings are not saved: add SettingsServer to ServerScriptService" end
end)
]==])
add("SettingsData", "ModuleScript", "ReplicatedStorage", [==[
-- ModuleScript named SettingsData in ReplicatedStorage. The list of settings shown in the menu (SettingsClient and CrosshairPreview read it).
local rgb = Color3.fromRGB
local COLORS = {White = rgb(255, 255, 255), Green = rgb(49, 254, 80), Cyan = rgb(0, 224, 253), Yellow = rgb(253, 219, 63), Orange = rgb(254, 138, 43), Red = rgb(254, 64, 64), Pink = rgb(255, 78, 207)}
local COLOR_NAMES = {"White", "Green", "Cyan", "Yellow", "Orange", "Red", "Pink"}
-- row: {key, title, description, kind, ...}  n/d/p = slider (min, max, step, default), b = on/off (default),
-- c = tap to cycle (options, default), s = colour swatches (options, default), e = edit button layout
local TABS = {
	{"Crosshair", {
		{"CrosshairStyle", "Style", "The shape of the crosshair.", "c", {"Dot", "Circle", "T shape", "Cross", "Cross + dot"}, "Dot"},
		{"CrosshairColor", "Colour", "Pick one that stands out on every map.", "s", COLOR_NAMES, "White"},
		{"CrosshairLength", "Length", "How long each line is.", "n", 2, 24, 1, 8},
		{"CrosshairThickness", "Thickness", "How thick the lines are.", "n", 1, 8, 1, 2},
		{"CrosshairGap", "Gap", "The space in the middle.", "n", 0, 20, 1, 5},
		{"CrosshairOpacity", "Opacity", "Lower is more see-through.", "p", 0.1, 1, 0.05, 1},
		{"CrosshairOutline", "Outline", "A black edge so it shows on bright maps.", "b", true},
		{"CrosshairScoped", "Show while scoped", "Keep the crosshair on screen when aiming down the scope.", "b", true},
		{"HitMarkers", "Hit marker", "Flash a marker on the crosshair when a shot lands.", "b", true},
	}},
	{"Controls", {
		{"LookSens", "Look sensitivity", "How fast the camera turns.", "d", 0.1, 2, 0.05, 0.5},
		{"AimSens", "Aim sensitivity", "Camera speed while aiming down sights.", "d", 0.1, 2, 0.05, 0.4},
		{"AimMode", "Aim", "Hold to aim, or press once to aim and again to stop. Phones: the Aim button.", "c", {"Hold", "Toggle"}, "Hold"},
		{"InvertLook", "Invert look", "Push up to look down.", "b", false},
		{"AimAssist", "Aim assist", "Touch and controller only: slows and gently pulls your aim near an enemy.", "b", true},
		{"AimAssistStrength", "Aim assist", "How strongly it slows and pulls.", "p", 0, 1, 0.05, 0.6},
		{"BtnLayout", "Button layout", "Move, resize, fade or hide the on-screen buttons.", "e"},
		{"FireScopes", "Fire button scopes", "Phones: hold the fire button to scope in, let go to shoot. Off: a separate Aim button.", "b", true},
	}},
	{"Video", {
		{"Fov", "Field of view", "How wide you can see.", "n", 70, 120, 1, 95},
		{"ScopeSee", "Scope see-through", "How see-through the scope overlay is.", "p", 0, 1, 0.05, 0.2},
		{"GunBob", "Gun bob and sway", "How much the gun moves as you walk and look around.", "p", 0, 1, 0.05, 1},
		{"CameraShake", "Camera shake", "How hard the camera kicks when you shoot or swing.", "p", 0, 1, 0.05, 1},
		{"ShowFps", "FPS and ping", "Show them in the bottom-left corner.", "b", false},
	}},
	{"Sound", {
		{"MasterVolume", "Master volume", "Every sound in the game.", "p", 0, 1, 0.05, 1},
		{"MusicVolume", "Music volume", "The background music in the menus and in rounds.", "p", 0, 1, 0.05, 0.5},
		{"CrateVolume", "Crate opening", "The sounds when you open a crate from the shop.", "p", 0, 1, 0.05, 1},
		{"HitSound", "Hit sound", "The sound when a shot or swing lands.", "b", true},
		{"HitVolume", "Hit sound volume", "How loud the hit sound is.", "p", 0, 1, 0.05, 1},
		{"KillSound", "Kill sound", "The sound when you get a kill.", "b", true},
		{"KillFxSounds", "Kill effect sounds", "Play a sound with kill effects.", "b", true},
	}},
	{"Game", {
		{"AutoSpawn", "Auto spawn", "Go straight back into the round after you are eliminated.", "b", false},
		{"KillEffects", "Kill effects", "What happens when a player is eliminated.", "b", true},
		{"KillFeed", "Kill feed", "The list of your kills in the top-right corner.", "b", true},
		{"KillText", "Kill text", "The name that pops up under the crosshair when you get a kill.", "b", true},
		{"RewardText", "Reward text", "The small cash and bonus text beside the crosshair.", "b", true},
		{"LevelPopups", "Level up & quest", "The pop-up in the middle of the screen when you level up or finish a quest.", "b", true},
	}},
}
local function defaultOf(it)
	local k = it[4]
	if k == "n" or k == "d" or k == "p" then return it[8] end
	if k == "b" then return it[5] end
	if k == "c" or k == "s" then return it[6] end
	return ""
end
local DEF = {}
for _, tab in TABS do
	for _, it in tab[2] do DEF[it[1]] = defaultOf(it) end
end
return {TABS = TABS, COLORS = COLORS, COLOR_NAMES = COLOR_NAMES, defaultOf = defaultOf, DEF = DEF}
]==])
add("SettingsServer", "Script", "ServerScriptService", [==[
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
]==])
add("SniperFX", "LocalScript", "SPS", [==[
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TS = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Config = require(RS:WaitForChild("SniperConfig"))
local remotes = RS:WaitForChild("SniperRemotes")
local lp, ws = Players.LocalPlayer, workspace
local rgb, v3 = Color3.fromRGB, Vector3.new
local half, center = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
local fxFolder = Instance.new("Folder")
fxFolder.Name = "SniperFX"
fxFolder.Parent = ws

local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function setting(name, default)
	local v = lp:GetAttribute(name)
	return if typeof(v) == typeof(default) then v else default
end
local function toolOf(char)
	local hum, tool = char and char:FindFirstChildOfClass("Humanoid"), char and char:FindFirstChildOfClass("Tool")
	if hum and hum.Health > 0 and tool and tool:GetAttribute("IsSniper") == true then return tool end
end
local function muzzleOf(tool)
	local h = tool:FindFirstChild("Handle")
	return h and h:FindFirstChild("Muzzle")
end
local function part(props, parent)
	local p = {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon}
	for k, v in props do p[k] = v end
	return mk("Part", p, parent)
end
local function playSound(name, parent, vol, speed)
	local id = Config.Sounds[name] or ""
	if id ~= "" then
		local s = mk("Sound", {SoundId = id, Volume = vol * (if name == "Shot" or name == "Impact" then 1 else setting("MasterVolume", 1) * setting("HitVolume", 1)), RollOffMaxDistance = 1500}, parent)
		if speed then s.PlaybackSpeed = speed end
		s:Play()
		Debris:AddItem(s, 6)
	end
end
local function burst(parent, n, life, props)
	local e = mk("ParticleEmitter", {Rate = 0, Texture = "", EmissionDirection = Enum.NormalId.Front})
	for k, v in props do e[k] = v end
	e.Parent = parent
	e:Emit(n)
	Debris:AddItem(e, life)
end
local function pop(p, time, goal)
	TS:Create(p, TweenInfo.new(time), goal):Play()
	Debris:AddItem(p, time + 0.05)
end

local function spawnTracer(origin, velocity, ignore, owner)
	local tr = part({Transparency = 0.15, Size = v3(0.1, 0.1, 1), Color = rgb(255, 225, 160)}, fxFolder)
	local custom = owner:GetAttribute("TracerColor")
	if owner:GetAttribute("TracerRainbow") == true then
		tr.Color = Color3.fromHSV(os.clock() * 0.8 % 1, 0.75, 1)
	elseif typeof(custom) == "Color3" then
		tr.Color = custom
	end
	local skip, params = {fxFolder, ignore}, RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	local pos, vel, age, conn = origin, velocity, 0, nil
	conn = RunService.RenderStepped:Connect(function(dt)
		age += dt
		local newVel = vel + v3(0, -Config.BulletGravity, 0) * dt
		local disp = (vel + newVel) * 0.5 * dt
		local hit, ended = ws:Raycast(pos, disp, params), false
		if hit then
			if hit.Instance:IsA("BasePart") and hit.Instance.Transparency >= 0.95 then
				table.insert(skip, hit.Instance)
				params.FilterDescendantsInstances = skip
			else
				disp, ended = hit.Position - pos, true
			end
		end
		local newPos = pos + disp
		local tail = math.min(6, (newPos - origin).Magnitude)
		if disp.Magnitude > 1e-3 and tail > 0.2 then
			tr.Size = v3(0.1, 0.1, tail)
			tr.CFrame = CFrame.lookAt(newPos - disp.Unit * tail / 2, newPos)
		end
		pos, vel = newPos, newVel
		if ended or age > Config.BulletLifetime or (pos - origin).Magnitude > Config.MaxRange then
			conn:Disconnect()
			pop(tr, 0.12, {Transparency = 1})
		end
	end)
end

local function muzzleFlash(tool, quiet)
	local att, handle = muzzleOf(tool), tool:FindFirstChild("Handle")
	if att and not quiet then
		Debris:AddItem(mk("PointLight", {Brightness = 3, Range = 12, Color = rgb(255, 200, 120)}, att), 0.06)
		burst(att, 6, 0.3, {Lifetime = NumberRange.new(0.05, 0.1), Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(12, 12), LightEmission = 1, Size = NumberSequence.new(1.4, 0), Color = ColorSequence.new(rgb(255, 210, 120))})
		burst(att, 10, 0.5, {Lifetime = NumberRange.new(0.12, 0.3), Speed = NumberRange.new(25, 55), SpreadAngle = Vector2.new(20, 20), Acceleration = v3(0, -20, 0), LightEmission = 1, Size = NumberSequence.new(0.12, 0), Color = ColorSequence.new(rgb(255, 190, 90))})
		burst(att, 4, 2.4, {Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(35, 35), Acceleration = v3(0, 1.6, 0), Size = NumberSequence.new(0.5, 2.6), Transparency = NumberSequence.new(0.6, 1), Color = ColorSequence.new(rgb(150, 150, 156))})
	end
	if handle then playSound("Shot", handle, 1.2) end
end

local function hookCharacter(char)
	char:GetAttributeChangedSignal("LocalShotSeq"):Connect(function()
		local aim, tool = char:GetAttribute("LocalShotAim"), toolOf(char)
		local cam = ws.CurrentCamera
		local fxTool = (cam and cam:FindFirstChild("SniperViewModel")) or tool
		local att = fxTool and muzzleOf(fxTool)
		if typeof(aim) ~= "Vector3" or not att or (aim - att.WorldPosition).Magnitude < 1 then return end
		local t = Config.ZeroRange / Config.MuzzleVelocity
		local dir = ((aim - att.WorldPosition).Unit + v3(0, 0.5 * Config.BulletGravity * t * t / Config.ZeroRange, 0)).Unit
		local quiet = char:GetAttribute("Aiming") == true
		if not quiet then spawnTracer(att.WorldPosition, dir * Config.MuzzleVelocity, char, lp) end
		pcall(muzzleFlash, fxTool, quiet)
	end)
end
if lp.Character then hookCharacter(lp.Character) end
lp.CharacterAdded:Connect(hookCharacter)

remotes:WaitForChild("FX").OnClientEvent:Connect(function(shooter, origin, velocity)
	if typeof(shooter) == "Instance" and shooter:IsA("Player") and typeof(origin) == "Vector3" and typeof(velocity) == "Vector3" then
		spawnTracer(origin, velocity, shooter.Character, shooter)
		local tool = toolOf(shooter.Character)
		if tool then pcall(muzzleFlash, tool, false) end
	end
end)

local marks = {}
local function disc(pos, normal, diameter, color, material, transp)
	return part({Size = v3(0.04, diameter, diameter), Color = color, Material = material, Transparency = transp, CFrame = CFrame.lookAt(pos + normal * 0.03, pos + normal) * CFrame.Angles(0, math.rad(90), 0)}, fxFolder)
end
local function addMark(p, life)
	table.insert(marks, p)
	if #marks > 60 then table.remove(marks, 1):Destroy() end
	task.delay(life, function()
		if p.Parent then pop(p, 1.2, {Transparency = 1}) end
	end)
end
remotes:WaitForChild("Impact").OnClientEvent:Connect(function(pos, normal, kind)
	if typeof(pos) ~= "Vector3" or typeof(normal) ~= "Vector3" or typeof(kind) ~= "string" then return end
	local flesh = kind == "Flesh"
	local blood = flesh
	local anchor = part({Transparency = 1, Size = v3(0.1, 0.1, 0.1), CFrame = CFrame.lookAt(pos, pos + normal)}, fxFolder)
	Debris:AddItem(anchor, 1.5)
	burst(anchor, 8, 1.5, {Lifetime = NumberRange.new(0.4, 0.9), Speed = NumberRange.new(2, 8), SpreadAngle = Vector2.new(35, 35), Drag = 3, Size = NumberSequence.new(0.4, 1.2), Transparency = NumberSequence.new(0.3, 1), Color = ColorSequence.new(if blood then rgb(170, 25, 25) else rgb(165, 160, 150))})
	if not flesh then
		burst(anchor, 5, 0.5, {Lifetime = NumberRange.new(0.1, 0.3), Speed = NumberRange.new(8, 22), SpreadAngle = Vector2.new(60, 60), LightEmission = 1, Size = NumberSequence.new(0.25, 0), Color = ColorSequence.new(rgb(255, 200, 110))})
		playSound("Impact", anchor, 0.8)
	end
	do
		pop(part({Color = if flesh then rgb(255, 120, 100) else rgb(255, 220, 150), Size = v3(0.5, 0.5, 0.5), Position = pos + normal * 0.1}, fxFolder), 0.12, {Size = v3(1.6, 1.6, 1.6), Transparency = 1})
		if not flesh then addMark(disc(pos, normal, 0.55, rgb(25, 25, 28), Enum.Material.SmoothPlastic, 0.1), 12) end
	end
	if blood then
		burst(anchor, 22, 1.2, {Lifetime = NumberRange.new(0.3, 0.7), Speed = NumberRange.new(8, 24), SpreadAngle = Vector2.new(42, 42), Acceleration = v3(0, -70, 0), Size = NumberSequence.new(0.28, 0.1), Color = ColorSequence.new(rgb(150, 10, 14))})
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = {fxFolder}
		for _ = 1, 3 do
			local hit = ws:Raycast(pos + v3((math.random() - 0.5) * 5, 0.5, (math.random() - 0.5) * 5), v3(0, -9, 0), rp)
			if hit and hit.Normal.Y > 0.5 then addMark(disc(hit.Position, hit.Normal, 0.5 + math.random() * 1.1, rgb(120, 8, 12), Enum.Material.SmoothPlastic, 0.05), 9) end
		end
	end
end)

local gui = mk("ScreenGui", {Name = "SniperHitMarker", ResetOnSpawn = false, DisplayOrder = 6, IgnoreGuiInset = true}, lp:WaitForChild("PlayerGui"))
local hitFrame = mk("Frame", {AnchorPoint = half, Position = center, Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, Visible = false}, gui)
local hitBars = {}
for _, p in {{-1, -1}, {1, -1}, {-1, 1}, {1, 1}} do
	table.insert(hitBars, mk("Frame", {AnchorPoint = half, Position = UDim2.new(0.5, p[1] * 7, 0.5, p[2] * 7), Size = UDim2.fromOffset(2, 8), Rotation = if p[1] * p[2] < 0 then 45 else -45, BorderSizePixel = 0}, hitFrame))
end
local hitToken = 0
remotes:WaitForChild("Hit").OnClientEvent:Connect(function(kind)
	if typeof(kind) ~= "string" then return end
	hitToken += 1
	local token = hitToken
	local kill = kind == "kill"
	for _, b in hitBars do
		b.BackgroundColor3 = if kill then rgb(255, 64, 64) elseif kind == "head" then rgb(255, 190, 60) else rgb(255, 255, 255)
	end
	hitFrame.Visible = setting("HitMarkers", true)
	if kill then
		if setting("KillSound", true) then playSound("Headshot", gui, 0.8, 1.5) end
	elseif setting("HitSound", true) then
		playSound(if kind == "body" or kind == "limb" then "Hit" else "Headshot", gui, 0.8)
	end
	task.delay(0.13, function()
		if hitToken == token then hitFrame.Visible = false end
	end)
end)
]==])
add("SniperInput", "LocalScript", "SPS", [==[
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Config = require(RS:WaitForChild("SniperConfig"))
local remotes = RS:WaitForChild("SniperRemotes")
local fireRemote = remotes:WaitForChild("Fire")
local poseEvent = RS:WaitForChild("PoseEvent")
local lp, ws = Players.LocalPlayer, workspace
local rgb, ud = Color3.fromRGB, UDim2.new

local function toolOf(char)
	local hum, tool = char and char:FindFirstChildOfClass("Humanoid"), char and char:FindFirstChildOfClass("Tool")
	if hum and hum.Health > 0 and tool and tool:GetAttribute("IsSniper") == true then return tool end
end
local function attr(name, default)
	local v = lp:GetAttribute(name)
	return if typeof(v) == typeof(default) then v else default
end

local hud = Instance.new("ScreenGui")
hud.Name = "SniperPads"
hud.ResetOnSpawn = false
hud.DisplayOrder = 6
hud.Parent = lp:WaitForChild("PlayerGui")

local aimOn, lastFire, reloadGap, cp, cpv = false, -100, 1.35, 0, 0
local function setZoom(i)
	lp:SetAttribute("ZoomIndex", math.clamp(i, 1, #Config.ZoomLevels))
end
local function reloading()
	return os.clock() - lastFire < reloadGap
end
local function setAim(on)
	if aimOn == on or (on and (reloading() or not toolOf(lp.Character))) then return end
	aimOn = on
	if lp.Character then lp.Character:SetAttribute("Aiming", on) end
	poseEvent:FireServer("Aim", on)
end

local aimRay = RaycastParams.new()
aimRay.FilterType = Enum.RaycastFilterType.Exclude
local function tryFire(tool)
	local char, cam, now = lp.Character, ws.CurrentCamera, os.clock()
	local gap = math.clamp(tool:GetAttribute("FireInterval") or tool:GetAttribute("BoltTime") or Config.MinFireInterval, Config.MinFireInterval, 5)
	if not (char and cam and tool.Parent == char) or now - lastFire < gap then return end
	lastFire, reloadGap = now, gap
	local ray = cam:ViewportPointToRay(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
	aimRay.FilterDescendantsInstances = {char, ws:FindFirstChild("SniperFX")}
	local hit = ws:Raycast(ray.Origin, ray.Direction * 3000, aimRay)
	local point = if hit then hit.Position else ray.Origin + ray.Direction * 3000
	char:SetAttribute("LocalShotAim", point)
	char:SetAttribute("LocalShotSeq", now)
	fireRemote:FireServer(point)
	if aimOn then
		task.delay(0.15, function()
			if aimOn then setAim(false) end
		end)
	end
end

local function padButton(text, name, pos, size, press)
	local b = Instance.new("TextButton")
	b.AnchorPoint, b.Position, b.Size = Vector2.new(1, 1), pos, UDim2.fromOffset(size, size)
	b.BackgroundColor3, b.BackgroundTransparency, b.BorderSizePixel = rgb(18, 20, 26), 0.35, 0
	b.Font, b.TextSize, b.Text, b.TextColor3, b.AutoButtonColor, b.Visible = Enum.Font.Arcade, 16, text, rgb(255, 255, 255), false, false
	Instance.new("UICorner", b).CornerRadius = UDim.new(0.5, 0)
	local stroke = Instance.new("UIStroke", b)
	stroke.Color, stroke.Transparency, stroke.Thickness = rgb(255, 255, 255), 0.5, 2
	b.Parent = hud
	b:SetAttribute("LayoutName", name)
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then press(input) end
	end)
	return b
end
local function onRelease(input, fn)
	local conn
	conn = input.Changed:Connect(function()
		if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
			conn:Disconnect()
			fn()
		end
	end)
end
local function aimPress(input)
	if attr("AimMode", "Hold") == "Toggle" then
		setAim(not aimOn)
	else
		setAim(true)
		onRelease(input, function() setAim(false) end)
	end
end
local firePad = padButton("FIRE", "FIRE", ud(1, -30, 0.64, 0), 84, function(input)
	local tool = toolOf(lp.Character)
	if not tool then return end
	if attr("FireScopes", true) then
		if reloading() then return end
		setAim(true)
		onRelease(input, function()
			local t = toolOf(lp.Character)
			if t and aimOn then tryFire(t) end
		end)
	else
		tryFire(tool)
	end
end)
local aimPad = padButton("AIM", "AIM", ud(1, -30, 0.4, 0), 64, aimPress)
local padMain = {firePad, aimPad}
local padZoom = {
	padButton("+", "ZOOMIN", ud(1, -30, 0.22, 0), 52, function() setZoom(attr("ZoomIndex", Config.DefaultZoomIndex) + 1) end),
	padButton("-", "ZOOMOUT", ud(1, -96, 0.22, 0), 52, function() setZoom(attr("ZoomIndex", Config.DefaultZoomIndex) - 1) end),
}

UIS.InputBegan:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.MouseButton2 and not processed then
		if attr("AimMode", "Hold") == "Toggle" then setAim(not aimOn) else setAim(true) end
	end
end)
UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 and attr("AimMode", "Hold") == "Hold" then
		setAim(false)
	end
end)
UIS.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseWheel and aimOn then
		setZoom(attr("ZoomIndex", Config.DefaultZoomIndex) + (if input.Position.Z > 0 then 1 else -1))
	end
end)

local hooked = setmetatable({}, {__mode = "k"})
local function hookTool(tool)
	if tool:IsA("Tool") and not hooked[tool] then
		hooked[tool] = true
		tool.Activated:Connect(function()
			if UIS.TouchEnabled and not UIS.MouseEnabled then return end
			tryFire(tool)
		end)
	end
end
local function hookCharacter(char)
	aimOn, lastFire = false, -100
	char.ChildAdded:Connect(hookTool)
	for _, c in char:GetChildren() do hookTool(c) end
	char:GetAttributeChangedSignal("LocalShotSeq"):Connect(function()
		cpv += (if char:GetAttribute("Aiming") == true then 0.35 else 0.9) * attr("CameraShake", 1)
	end)
end
if lp.Character then hookCharacter(lp.Character) end
lp.CharacterAdded:Connect(hookCharacter)

local function hideBackpack()
	pcall(game.StarterGui.SetCoreGuiEnabled, game.StarterGui, Enum.CoreGuiType.Backpack, false)
end
hideBackpack()
lp.CharacterAdded:Connect(function() task.delay(1, hideBackpack) end)

local lastEquip, freeCam = 0, false
RunService.RenderStepped:Connect(function()
	local char, now = lp.Character, os.clock()
	local tool = toolOf(char)
	if lp:GetAttribute("InMap") == true then
		if lp.CameraMode ~= Enum.CameraMode.LockFirstPerson then lp.CameraMode = Enum.CameraMode.LockFirstPerson end
		freeCam = false
	elseif not freeCam then
		freeCam = true
		lp.CameraMode = Enum.CameraMode.Classic
	end
	if not tool and char and now - lastEquip > 0.3 then
		lastEquip = now
		local bp, hum = lp:FindFirstChildOfClass("Backpack"), char:FindFirstChildOfClass("Humanoid")
		local t = bp and bp:FindFirstChildWhichIsA("Tool")
		if t and hum and hum.Health > 0 and not char:FindFirstChildOfClass("Tool") then hum:EquipTool(t) end
	end
	if tool and not aimOn and lastFire > 0 and not reloading() and attr("AimMode", "Hold") == "Hold" and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then setAim(true) end
	for _, b in padMain do b.Visible = UIS.TouchEnabled and tool ~= nil end
	aimPad:SetAttribute("Faded", attr("FireScopes", true))
	for _, b in padZoom do b.Visible = UIS.TouchEnabled and aimOn end
end)

RunService:BindToRenderStep("SniperCam", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local cam = ws.CurrentCamera
	lp:SetAttribute("ReloadP", if toolOf(lp.Character) then (os.clock() - lastFire) / reloadGap else 2)
	if not cam or not toolOf(lp.Character) then return end
	local base = attr("Fov", 95)
	local target = base + attr("FovExtra", 0)
	if aimOn then
		target = Config.HipAimFov + (attr("ScopeFov", base) - Config.HipAimFov) * attr("ScopeAlpha", 0)
	end
	cam.FieldOfView += (target - cam.FieldOfView) * (1 - math.exp(-dt * 14))
	cpv += (-110 * cp - 14 * cpv) * dt
	cp += cpv * dt
	cam.CFrame *= CFrame.Angles(cp * 0.06 * math.clamp(cam.FieldOfView / base, 0.25, 1), 0, 0)
end)
]==])
add("SniperScope", "LocalScript", "SPS", [==[
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TS = game:GetService("TweenService")
local Config = require(RS:WaitForChild("SniperConfig"))
local lp, ws = Players.LocalPlayer, workspace
local rgb, ud = Color3.fromRGB, UDim2.new
local half, center = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)

local function setting(name, default)
	local v = lp:GetAttribute(name)
	return if typeof(v) == typeof(default) then v else default
end
local function toolOf(char)
	local hum, tool = char and char:FindFirstChildOfClass("Humanoid"), char and char:FindFirstChildOfClass("Tool")
	if hum and hum.Health > 0 and tool and tool:GetAttribute("IsSniper") == true then return tool end
end
local function frame(parent, size, pos, color, transp)
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Size, f.Position, f.BackgroundColor3 = half, size, pos, color
	f.BackgroundTransparency, f.BorderSizePixel = transp or 0, 0
	f.Parent = parent
	return f
end
local function label(parent, y, size)
	local l = Instance.new("TextLabel")
	l.AnchorPoint, l.Size, l.Position, l.BackgroundTransparency = half, UDim2.fromOffset(180, 26), UDim2.fromScale(0.5, y), 1
	l.Font, l.TextSize, l.TextColor3, l.Text = Enum.Font.Arcade, size, rgb(235, 235, 235), ""
	l.Parent = parent
	return l
end

local hud = Instance.new("ScreenGui")
hud.Name, hud.ResetOnSpawn, hud.DisplayOrder, hud.IgnoreGuiInset = "SniperCrosshair", false, 4, true
hud.Parent = lp:WaitForChild("PlayerGui")
local crosshair = frame(hud, UDim2.fromOffset(40, 40), center, rgb(0, 0, 0), 1)
crosshair.Visible = false
local XH = {White = rgb(255, 255, 255), Green = rgb(49, 254, 80), Cyan = rgb(0, 224, 253), Yellow = rgb(253, 219, 63), Orange = rgb(254, 138, 43), Red = rgb(254, 64, 64), Pink = rgb(255, 78, 207)}
local kick = Instance.new("UIScale")
local function applyCrosshair()
	crosshair:ClearAllChildren()
	kick.Parent = crosshair
	local style, th, gap, len, op = setting("CrosshairStyle", "Dot"), setting("CrosshairThickness", 2), setting("CrosshairGap", 5), setting("CrosshairLength", 8), setting("CrosshairOpacity", 1)
	local color, outline, mid = XH[setting("CrosshairColor", "White")] or XH.White, setting("CrosshairOutline", true), gap + len / 2
	local function box(w, h, x, y, round)
		local f = frame(crosshair, UDim2.fromOffset(w, h), ud(0.5, x, 0.5, y), color, if round then 1 else 1 - op)
		if round then
			Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0)
			local st = Instance.new("UIStroke", f)
			st.Color, st.Thickness, st.Transparency = color, th, 1 - op
		elseif outline then
			local st = Instance.new("UIStroke", f)
			st.ApplyStrokeMode, st.Color, st.Thickness, st.Transparency = Enum.ApplyStrokeMode.Border, rgb(0, 0, 0), 1, 1 - op
		end
	end
	if style == "Circle" then
		box(mid * 2, mid * 2, 0, 0, true)
		return
	end
	if style ~= "Dot" then
		box(len, th, -mid, 0) box(len, th, mid, 0) box(th, len, 0, mid)
		if style ~= "T shape" then box(th, len, 0, -mid) end
	end
	if style == "Dot" or style == "Cross + dot" then box(th + 1, th + 1, 0, 0) end
end
for _, n in {"Style", "Length", "Thickness", "Gap", "Opacity", "Color", "Outline"} do
	lp:GetAttributeChangedSignal("Crosshair" .. n):Connect(applyCrosshair)
end
applyCrosshair()

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "SniperScopeUI", false, true, -5
gui.Parent = lp.PlayerGui
local root = Instance.new("CanvasGroup")
root.Size, root.BackgroundTransparency, root.GroupTransparency, root.Visible = UDim2.fromScale(1, 1), 1, 1, false
root.Parent = gui
local bars = {}
for i = 1, 4 do bars[i] = frame(root, UDim2.fromOffset(0, 0), center, rgb(0, 0, 0)) end
for _, b in bars do b.AnchorPoint = Vector2.new(0, 0) end
local lens = frame(root, UDim2.fromOffset(100, 100), center, rgb(0, 0, 0), 1)
Instance.new("UICorner", lens).CornerRadius = UDim.new(0.5, 0)
local lensStroke = Instance.new("UIStroke", lens)
lensStroke.Color = rgb(0, 0, 0)
local reticle, ticks = {}, {}
local function rl(size, transp)
	local f = frame(lens, size, center, rgb(10, 10, 10), transp)
	table.insert(reticle, f)
	return f
end
rl(ud(1, 0, 0, 1), 0.15)
rl(ud(0, 1, 1, 0), 0.15)
frame(lens, UDim2.fromOffset(4, 4), center, rgb(220, 40, 40))
for _, horizontal in {true, false} do
	for _, sign in {-1, 1} do
		for k = 1, 10 do
			local len = if k % 5 == 0 then 14 else 8
			table.insert(ticks, {f = rl(if horizontal then UDim2.fromOffset(2, len) else UDim2.fromOffset(len, 2), 0.05), k = k, h = horizontal, sign = sign})
		end
	end
end
local RET = {Black = rgb(10, 10, 10), Red = rgb(230, 40, 40), Green = rgb(60, 230, 90), White = rgb(245, 245, 245)}
local function applyReticle()
	for _, f in reticle do f.BackgroundColor3 = RET[setting("ReticleColor", "Black")] or RET.Black end
end
applyReticle()
lp:GetAttributeChangedSignal("ReticleColor"):Connect(applyReticle)
local zoomLabel, rangeLabel = label(lens, 0.955, 20), label(lens, 0.045, 18)

local function currentFov()
	return math.deg(2 * math.atan(math.tan(math.rad(Config.BaseFov) / 2) / Config.ZoomLevels[setting("ZoomIndex", Config.DefaultZoomIndex)]))
end
local function layoutScope()
	local cam = ws.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local d = math.floor(vp.Y * 0.92)
	local sw, ch = math.max(0, math.floor((vp.X - d) / 2)), math.max(0, math.floor((vp.Y - d) / 2))
	lens.Size = UDim2.fromOffset(d, d)
	lensStroke.Thickness = d * 0.3
	local see = setting("ScopeSee", 0.2)
	lensStroke.Transparency = see
	for _, bar in bars do bar.BackgroundTransparency = see end
	bars[1].Position, bars[1].Size = UDim2.fromOffset(0, 0), ud(0, sw, 1, 0)
	bars[2].Position, bars[2].Size = ud(1, -sw, 0, 0), ud(0, sw, 1, 0)
	bars[3].Position, bars[3].Size = UDim2.fromOffset(0, 0), ud(1, 0, 0, ch)
	bars[4].Position, bars[4].Size = ud(0, 0, 1, -ch), ud(1, 0, 0, ch)
	local pxPerMil = (vp.Y / 2) / math.tan(math.rad(currentFov()) / 2) * 0.001
	for _, t in ticks do
		local off = t.k * pxPerMil * t.sign
		t.f.Visible = math.abs(off) < d * 0.46 and math.abs(off) > 6
		t.f.Position = if t.h then ud(0.5, off, 0.5, 0) else ud(0.5, 0, 0.5, off)
	end
	zoomLabel.Text = Config.ZoomLevels[setting("ZoomIndex", Config.DefaultZoomIndex)] .. "x"
	lp:SetAttribute("ScopeFov", currentFov())
end
if lp:GetAttribute("ZoomIndex") == nil then lp:SetAttribute("ZoomIndex", Config.DefaultZoomIndex) end
lp:GetAttributeChangedSignal("ZoomIndex"):Connect(layoutScope)
lp:GetAttributeChangedSignal("ScopeSee"):Connect(layoutScope)
local function watchCamera()
	if ws.CurrentCamera then ws.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutScope) end
	layoutScope()
end
watchCamera()
ws:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)

local function hookCharacter(char)
	char:GetAttributeChangedSignal("LocalShotSeq"):Connect(function()
		kick.Scale = 1.8
		TS:Create(kick, TweenInfo.new(0.2), {Scale = 1}):Play()
		if char:GetAttribute("Aiming") ~= true then return end
		root.Position = UDim2.fromOffset(math.random(-4, 4), 8)
		TS:Create(root, TweenInfo.new(0.35, Enum.EasingStyle.Back), {Position = UDim2.fromOffset(0, 0)}):Play()
	end)
end
if lp.Character then hookCharacter(lp.Character) end
lp.CharacterAdded:Connect(hookCharacter)

local alpha, aimStart, wasAiming, lastRange = 0, 0, false, 0
local rangeRay = RaycastParams.new()
rangeRay.FilterType = Enum.RaycastFilterType.Exclude
RunService.RenderStepped:Connect(function(dt)
	local cam, char, now = ws.CurrentCamera, lp.Character, os.clock()
	local tool = toolOf(char)
	local aiming = tool ~= nil and char:GetAttribute("Aiming") == true
	if aiming and not wasAiming then aimStart = now end
	wasAiming = aiming
	local scoped = aiming and now - aimStart > Config.ScopeEnterDelay
	alpha += ((if scoped then 1 else 0) - alpha) * (1 - math.exp(-dt * (if scoped then 12 else 20)))
	lp:SetAttribute("ScopeAlpha", alpha)
	root.Visible = alpha > 0.02
	root.GroupTransparency = 1 - alpha
	crosshair.Visible = tool ~= nil and (alpha < 0.5 or setting("CrosshairScoped", true))
	rangeLabel.Visible = true
	if rangeLabel.Visible and alpha > 0.5 and cam and now - lastRange > 0.15 then
		lastRange = now
		rangeRay.FilterDescendantsInstances = {char, ws:FindFirstChild("SniperFX")}
		local hit = ws:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * 3000, rangeRay)
		rangeLabel.Text = if hit then "RNG " .. math.floor((hit.Position - cam.CFrame.Position).Magnitude + 0.5) else "RNG ---"
	end
end)
]==])
add("SniperViewModel", "LocalScript", "SPS", [==[
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local lp, ws = Players.LocalPlayer, workspace
local rgb, v3 = Color3.fromRGB, Vector3.new

local SCALE, OFFSET = 0.5, v3(0.7, -0.58, -1.9)
local HAND_R, HAND_L = v3(0.3, -0.2, 0.95), v3(0, -0.45, -2)
local ARM_W, ARM_L = 0.55, 3

local function setting(name, default)
	local v = lp:GetAttribute(name)
	return if typeof(v) == typeof(default) then v else default
end
local function toolOf(char)
	local hum, tool = char and char:FindFirstChildOfClass("Humanoid"), char and char:FindFirstChildOfClass("Tool")
	if hum and hum.Health > 0 and tool and tool:GetAttribute("IsSniper") == true then return tool end
end
local function lookAngles(cf)
	local l = cf.LookVector
	return math.atan2(-l.X, -l.Z), math.asin(math.clamp(l.Y, -1, 1))
end
local function newPart(name, color, material)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = name, true, false, false, false, false
	p.Material, p.Color, p.Size, p.TopSurface, p.BottomSurface = material or Enum.Material.SmoothPlastic, color, v3(0.3, 0.3, 0.3), Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end

local vm = {pairs = {}, parts = {}, frames = {}, arms = {}, shown = false, equipAt = 0, syncAt = 0, retryAt = 0, bob = 0, sx = 0, sy = 0, sprint = 0, yaw = 0, pitch = 0, kz = 0, kzv = 0, kp = 0, kpv = 0, kr = 0, krv = 0}
local lastShotAt, ejectedAt = -100, -100
local function ss(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function flickDrop(cp)
	if cp < 0.29 or cp >= 0.96 then return 0 end
	if cp < 0.48 then
		local t = (cp - 0.29) / 0.19
		return t * t
	end
	if cp < 0.83 then return 1 end
	local t = (cp - 0.83) / 0.13
	return (1 - t) ^ 3
end

local function destroyVM()
	if vm.model then vm.model:Destroy() end
	vm.model, vm.tool, vm.built, vm.shown = nil, nil, nil, false
	vm.retryAt = os.clock() + 0.25
	vm.pairs, vm.parts, vm.frames, vm.arms = {}, {}, {}, {}
end
local function makeRig(char)
	local was = char.Archivable
	char.Archivable = true
	local ok, rig = pcall(function() return char:Clone() end)
	char.Archivable = was
	if not ok or not rig then return nil end
	rig.Name = "SniperArms"
	for _, d in rig:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Accessory") or d:IsA("Tool") or d:IsA("Animator") or d:IsA("JointInstance") or d:IsA("Decal") or d:IsA("Sound") or d:IsA("ForceField") then d:Destroy() end
	end
	for _, d in rig:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow, d.LocalTransparencyModifier = true, false, false, false, false, 0
			d.Transparency = if d.Name == "Left Arm" or d.Name == "Right Arm" then 0 else 1
		end
	end
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType, hum.HealthDisplayType = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff
		pcall(function() hum.EvaluateStateMachine = false end)
	end
	if not (rig:FindFirstChild("Left Arm") and rig:FindFirstChild("Right Arm")) then
		rig:Destroy()
		return nil
	end
	return rig
end
local function buildVM(tool, char)
	destroyVM()
	local realHandle = tool:FindFirstChild("Handle")
	if not (realHandle and realHandle:IsA("BasePart")) then return end
	local model = Instance.new("Model")
	model.Name = "SniperViewModel"
	for _, p in tool:GetChildren() do
		if p:IsA("BasePart") then
			local c = p:Clone()
			for _, d in c:GetChildren() do
				if d:IsA("Weld") or d:IsA("WeldConstraint") or d:IsA("Attachment") or d:IsA("BaseScript") or d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("Constraint") then d:Destroy() end
			end
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow, c.LocalTransparencyModifier = true, false, false, false, false, 0
			c.Size, c.Parent = p.Size * SCALE, model
			table.insert(vm.pairs, {real = p, clone = c, weld = p:FindFirstChildOfClass("Weld"), rel = realHandle.CFrame:ToObjectSpace(p.CFrame)})
			table.insert(vm.parts, c)
			table.insert(vm.frames, CFrame.new())
			if p == realHandle then
				c.Transparency = 1
				local att = Instance.new("Attachment")
				att.Name, att.Position, att.Parent = "Muzzle", v3(0, 0.125, -4.8) * SCALE, c
			end
		end
	end
	local okBuild = #vm.pairs >= 5
	for _, pr in vm.pairs do
		if pr.rel.Position.Magnitude > 9 then okBuild = false end
	end
	if not okBuild then
		destroyVM()
		model:Destroy()
		return
	end
	local rig = makeRig(char)
	if rig then
		rig.Parent = model
		vm.arms.ArmR, vm.arms.ArmL = rig["Right Arm"], rig["Left Arm"]
	else
		for _, n in {"ArmR", "ArmL"} do
			local src = char:FindFirstChild(if n == "ArmR" then "Right Arm" else "Left Arm")
			local a = if src then src:Clone() else newPart(n, rgb(224, 172, 130))
			a:ClearAllChildren()
			a.Name, a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch, a.CastShadow, a.Transparency, a.LocalTransparencyModifier = n, true, false, false, false, false, 0, 0
			a.Parent = model
			vm.arms[n] = a
		end
	end
	vm.model, vm.tool, vm.built, vm.equipAt, vm.sizedK = model, tool, tool:GetAttribute("SniperModel"), os.clock(), 1
end
local function arm(name, hand, dir, k)
	local p = vm.arms[name]
	local u = dir.Unit
	local w, l = ARM_W * k, ARM_L * k
	p.Size = v3(w, l, w)
	p.CFrame = CFrame.lookAt(hand + u * (l / 2), hand + u * l) * CFrame.Angles(-math.pi / 2, 0, 0)
end
local function spring(p, v, dt)
	v += (-90 * p - 12 * v) * dt
	return p + v * dt, v
end

local function hookCharacter(char)
	char:GetAttributeChangedSignal("LocalShotSeq"):Connect(function()
		lastShotAt = os.clock()
	end)
end
if lp.Character then hookCharacter(lp.Character) end
lp.CharacterAdded:Connect(hookCharacter)

local shells = {}
local rifleHidden, lastTool, hideConn, seenAt = false, nil, nil, 0
local function setRifleHidden(tool, hidden)
	if rifleHidden == hidden and lastTool == tool then return end
	rifleHidden = hidden
	if hideConn then hideConn:Disconnect() hideConn = nil end
	if not tool then return end
	local v = if hidden then 1 else 0
	for _, d in tool:GetDescendants() do
		if d:IsA("BasePart") then d.LocalTransparencyModifier = v end
	end
	if hidden then
		hideConn = tool.DescendantAdded:Connect(function(d)
			if d:IsA("BasePart") then d.LocalTransparencyModifier = 1 end
		end)
	end
end

RunService:BindToRenderStep("SniperViewModel", Enum.RenderPriority.Camera.Value + 5, function(dt)
	local cam, char = ws.CurrentCamera, lp.Character
	local tool = toolOf(char)
	local alpha = setting("ScopeAlpha", 0)
	if tool ~= lastTool then
		rifleHidden = true
		setRifleHidden(lastTool, false)
		lastTool = tool
		seenAt = os.clock()
	end
	setRifleHidden(tool, alpha > 0.6 or vm.shown)
	for _, n in {"Left Arm", "Right Arm"} do
		local a = tool and char:FindFirstChild(n)
		if a then a.LocalTransparencyModifier = if alpha > 0.6 or vm.shown then 1 else 0 end
	end
	local head = char and char:FindFirstChild("Head")
	if not (cam and tool and head and (cam.CFrame.Position - head.Position).Magnitude < 3 and alpha <= 0.6) then
		vm.shown = false
		if vm.model then vm.model.Parent = nil end
		if not tool and vm.tool then destroyVM() end
		return
	end
	local now, realHandle, root = os.clock(), tool:FindFirstChild("Handle"), char:FindFirstChild("HumanoidRootPart")
	if vm.tool ~= tool or vm.built ~= tool:GetAttribute("SniperModel") or not vm.model then
		if now - seenAt < 0.35 or now < vm.retryAt then return end
		buildVM(tool, char)
	end
	if not vm.model or not realHandle then return end
	vm.model.Parent, vm.shown = cam, true

	local vel = if root then root.AssemblyLinearVelocity else v3(0, 0, 0)
	local flat = v3(vel.X, 0, vel.Z).Magnitude
	local gb = setting("GunBob", 1)
	local amp = math.min(flat / 18, 1) * gb
	local K = math.tan(math.rad(setting("Fov", 95)) / 2) / math.tan(math.rad(35))
	local S = SCALE * K
	if math.abs(K - vm.sizedK) > 0.004 then
		vm.sizedK = K
		for _, pr in vm.pairs do
			pr.clone.Size = pr.real.Size * S
			local m = pr.clone:FindFirstChild("Muzzle")
			if m then m.Position = v3(0, 0.125, -4.8) * S end
		end
	end
	vm.sprint = 0
	vm.bob += dt * math.min(flat, 28) * 0.2
	local yaw, pitch = lookAngles(cam.CFrame)
	local dYaw, dPitch, dts = (yaw - vm.yaw + math.pi) % (2 * math.pi) - math.pi, pitch - vm.pitch, math.max(dt, 1 / 240)
	vm.yaw, vm.pitch = yaw, pitch
	local follow = 1 - math.exp(-dt * 9)
	vm.sx += (math.clamp(-dYaw / dts * 0.012, -0.14, 0.14) * gb - vm.sx) * follow
	vm.sy += (math.clamp(dPitch / dts * 0.012, -0.1, 0.1) * gb - vm.sy) * follow
	vm.kz, vm.kzv = spring(vm.kz, vm.kzv, dt)
	vm.kp, vm.kpv = spring(vm.kp, vm.kpv, dt)
	vm.kr, vm.krv = spring(vm.kr, vm.krv, dt)
	local sp, sx, sy = vm.sprint, vm.sx, vm.sy
	local draw = (1 - math.clamp((now - vm.equipAt) / 0.65, 0, 1)) ^ 3
	local cp = setting("ReloadP", 2)
	local drop = if cp >= 0 and cp < 1 then flickDrop(cp) else 0
	if cp >= 0.3 and cp < 1 and ejectedAt ~= lastShotAt then
		ejectedAt, vm.eject = lastShotAt, true
	end

	local offset = (OFFSET + v3(
		math.sin(vm.bob) * 0.025 * amp * (1 + sp) + sx + 0.12 * sp + 1.6 * drop + setting("VmX", 0),
		-math.abs(math.sin(vm.bob)) * 0.028 * amp + math.sin(now * 1.3) * 0.004 * gb - 0.25 * sp + sy - 0.9 * draw - 3.2 * drop + setting("VmY", 0),
		vm.kz + 0.15 * sp + 0.3 * drop + setting("VmZ", 0)
	)) * v3(K, K, 1)
	local base = cam.CFrame * CFrame.new(offset)
		* CFrame.Angles(vm.kp + setting("VmPitch", 0) + 0.5 * draw + 0.55 * drop + sy * 0.5 + math.rad(4), math.rad(12) + setting("VmYaw", 0) + 0.25 * drop + math.rad(14) * sp - sx * 0.6, vm.kr + setting("VmRoll", 0) - math.rad(8) - math.rad(6) * sp - 0.35 * drop - sx * 0.4)
	for i, pr in vm.pairs do
		local wd = pr.weld
		local rel = if wd and wd.Part0 == realHandle and wd.Part1 == pr.real then wd.C0 * wd.C1:Inverse() else pr.rel
		vm.frames[i] = base * CFrame.new(rel.Position * S) * (rel - rel.Position)
	end
	if now - vm.syncAt > 0.5 then
		vm.syncAt = now
		for _, pr in vm.pairs do
			if pr.clone.Name ~= "Handle" then pr.clone.Color, pr.clone.Material = pr.real.Color, pr.real.Material end
		end
	end
	ws:BulkMoveTo(vm.parts, vm.frames, Enum.BulkMoveMode.FireCFrameChanged)
	local cf = cam.CFrame
	if vm.eject then
		vm.eject = false
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material = v3(0.05, 0.05, 0.16), rgb(255, 205, 50), Enum.Material.Metal
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.CFrame = base * CFrame.new(v3(0.3, 0.2, 0.1) * S)
		p.Parent = cam
		table.insert(shells, {p = p, v = cf:VectorToWorldSpace(v3(2 + math.random(), 2.2, 0.6 + math.random() * 0.6)), born = now})
	end
	for i = #shells, 1, -1 do
		local s = shells[i]
		if now - s.born > 0.8 then
			s.p:Destroy()
			table.remove(shells, i)
		else
			s.v += v3(0, -24 * dt, 0)
			s.p.CFrame = s.p.CFrame * CFrame.Angles(dt * 14, dt * 9, 0) + s.v * dt
		end
	end
	local handR = base:PointToWorldSpace(v3(HAND_R.X, HAND_R.Y + setting("VmHandY", 0), HAND_R.Z + setting("VmHandZ", 0)) * S)
	local handL = base:PointToWorldSpace(HAND_L * S)
	arm("ArmR", handR, cf:VectorToWorldSpace(v3(0.15, -1.6, 0.7)), K)
	arm("ArmL", handL, cf:VectorToWorldSpace(v3(0.5, -1.8, 1.3)), K)
end)
]==])
add("ThirdArms", "LocalScript", "SPS", [==[
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(RS:WaitForChild("SniperConfig"))
local fxRemote = RS:WaitForChild("SniperRemotes"):WaitForChild("FX")
local lp = Players.LocalPlayer
local rigs = {}

local function flickDrop(cp)
	if cp < 0.48 then
		local t = (cp - 0.29) / 0.19
		return t * t
	end
	if cp < 0.83 then return 1 end
	local t = (cp - 0.83) / 0.13
	return (1 - t) ^ 3
end
local function ss(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function track(char)
	local torso = char:WaitForChild("Torso", 10)
	local rs, ls = torso and torso:WaitForChild("Right Shoulder", 5), torso and torso:WaitForChild("Left Shoulder", 5)
	if not (rs and ls) then return end
	rigs[char] = {rs = rs, ls = ls, rc = rs.C0, lc = ls.C0, kick = 0, kv = 0, shot = -10, hold = 0}
end
local function untrack(char)
	local r = rigs[char]
	if r then
		r.rs.C0, r.ls.C0 = r.rc, r.lc
		rigs[char] = nil
	end
end
local function watch(p)
	if p.Character then task.spawn(track, p.Character) end
	p.CharacterAdded:Connect(function(c) task.spawn(track, c) end)
	p.CharacterRemoving:Connect(untrack)
end
for _, p in Players:GetPlayers() do
	if p ~= lp then watch(p) end
end
Players.PlayerAdded:Connect(function(p)
	if p ~= lp then watch(p) end
end)

fxRemote.OnClientEvent:Connect(function(shooter)
	local char = typeof(shooter) == "Instance" and shooter:IsA("Player") and shooter.Character
	local r = char and rigs[char]
	if r then
		r.shot = os.clock()
		r.kv += 7
	end
end)

RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 1 / 20)
	local now = os.clock()
	for char, r in rigs do
		local tool = char:FindFirstChildOfClass("Tool")
		local armed = tool ~= nil and tool:GetAttribute("IsSniper") == true
		r.hold += ((if armed then 1 else 0) - r.hold) * (1 - math.exp(-dt * 10))
		r.kv += (-120 * r.kick - 14 * r.kv) * dt
		r.kick += r.kv * dt
		local gap = if tool then math.clamp(tool:GetAttribute("FireInterval") or tool:GetAttribute("BoltTime") or Config.BoltTime, 0.6, 3) else 1
		local cp = (now - r.shot) / gap
		local bolt = if cp >= 0.29 and cp < 0.96 then flickDrop(cp) else 0
		local aim = if char:GetAttribute("Aiming") == true then 1 else 0
		r.rs.C0 = r.rc * CFrame.Angles(0, 0, r.hold * (0.12 + 0.06 * aim - 0.55 * bolt) + r.kick * 0.05)
		r.ls.C0 = r.lc * CFrame.Angles(0, -0.3 * r.hold, 0) * CFrame.Angles(0, 0, -r.hold * (1.4 + 0.1 * aim - 0.5 * bolt) - r.kick * 0.04)
	end
end)
]==])
local roots = {ServerScriptService = SSS, ReplicatedStorage = RS, SPS = SPS}
local old = {SniperClient = true, CharacterAnimation = true, VoxelServer = true, ShopClient = true, StaminaHud = true}
local removed, written = 0, 0
for _, d in game:GetDescendants() do
	if old[d.Name] and (d:IsA("LuaSourceContainer")) and not d:IsDescendantOf(game:GetService("CoreGui")) then
		d:Destroy()
		removed += 1
	end
end
for _, e in list do
	local parent = roots[e[3]]
	local s = parent:FindFirstChild(e[1])
	if s and s.ClassName ~= e[2] then s:Destroy() s = nil end
	if not s then
		s = Instance.new(e[2])
		s.Name = e[1]
		s.Parent = parent
	end
	s.Source = e[4]
	written += 1
end
CH:SetWaypoint("Flick update")
warn(string.format("Flick update installed: %d scripts written, %d old scripts removed", written, removed))
end
button.Click:Connect(function()
	local ok, err = pcall(install)
	if not ok then warn("Flick update failed: " .. tostring(err)) end
end)
