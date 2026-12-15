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
