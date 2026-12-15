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
