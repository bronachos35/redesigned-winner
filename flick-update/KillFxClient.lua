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
