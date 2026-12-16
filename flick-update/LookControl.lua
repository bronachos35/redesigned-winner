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
	local newPitch = math.clamp(prevPitch + dPitch * factor * (if attr("InvertLook", false) then -1 else 1) + pullPitch, -math.rad(78), math.rad(78))
	cam.CFrame = CFrame.new(cam.CFrame.Position) * CFrame.fromEulerAnglesYXZ(newPitch, newYaw, 0)
end)

RunService:BindToRenderStep("LookControlOut", Enum.RenderPriority.Camera.Value + 6, function()
	local cam = ws.CurrentCamera
	if cam then prevYaw, prevPitch = angles(cam.CFrame) end
end)
