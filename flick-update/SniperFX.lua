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
