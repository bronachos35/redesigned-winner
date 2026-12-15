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
