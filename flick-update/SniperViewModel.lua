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
