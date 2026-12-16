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
hud.IgnoreGuiInset = true
hud.Parent = lp:WaitForChild("PlayerGui")

local aimOn, lastFire, reloadGap, cp, cpv = false, -100, 1.35, 0, 0
local kickApplied, holdWant = 0, false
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
	if not (char and cam and tool.Parent == char) or now - lastFire < gap then return false end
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
	return true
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
		holdWant = true
		setAim(true)
		onRelease(input, function()
			holdWant = false
			setAim(false)
		end)
	end
end
local firePad = padButton("FIRE", "FIRE", ud(1, -30, 0.64, 0), 84, function(input)
	local tool = toolOf(lp.Character)
	if not tool then return end
	if attr("FireScopes", true) then
		if aimOn then
			tryFire(tool)
			return
		end
		if attr("AimMode", "Hold") == "Hold" then
			holdWant = true
			setAim(true)
			onRelease(input, function()
				holdWant = false
				local t = toolOf(lp.Character)
				if aimOn and not (t and tryFire(t)) then setAim(false) end
			end)
		elseif not reloading() then
			setAim(true)
		end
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
	if not tool then
		holdWant = false
		if aimOn then setAim(false) end
	elseif holdWant and not aimOn and not reloading() then
		setAim(true)
	end
	firePad.Visible = UIS.TouchEnabled and tool ~= nil
	aimPad.Visible = UIS.TouchEnabled and tool ~= nil and (not attr("FireScopes", true) or (aimOn and attr("AimMode", "Hold") == "Toggle"))
	aimPad:SetAttribute("Faded", attr("FireScopes", true))
	for _, b in padZoom do b.Visible = UIS.TouchEnabled and aimOn end
end)

RunService:BindToRenderStep("SniperCam", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local cam = ws.CurrentCamera
	lp:SetAttribute("ReloadP", if toolOf(lp.Character) then (os.clock() - lastFire) / reloadGap else 2)
	if not cam or not toolOf(lp.Character) then
		if cam and kickApplied ~= 0 then
			cam.CFrame *= CFrame.Angles(-kickApplied, 0, 0)
			kickApplied, cp, cpv = 0, 0, 0
		end
		return
	end
	local base = attr("Fov", 95)
	local target = base + attr("FovExtra", 0)
	if aimOn then
		target = Config.HipAimFov + (attr("ScopeFov", base) - Config.HipAimFov) * attr("ScopeAlpha", 0)
	end
	cam.FieldOfView += (target - cam.FieldOfView) * (1 - math.exp(-dt * 14))
	cpv += (-110 * cp - 14 * cpv) * dt
	cp += cpv * dt
	local kick = cp * 0.06 * math.clamp(cam.FieldOfView / base, 0.25, 1)
	cam.CFrame *= CFrame.Angles(kick - kickApplied, 0, 0)
	kickApplied = kick
end)
