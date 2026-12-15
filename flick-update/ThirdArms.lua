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
