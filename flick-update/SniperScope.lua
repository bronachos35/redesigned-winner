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
