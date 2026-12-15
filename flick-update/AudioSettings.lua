local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local lp = Players.LocalPlayer

local base = setmetatable({}, {__mode = "k"})
local function attr(name, default)
	local v = lp:GetAttribute(name)
	return if typeof(v) == "number" then v else default
end
local function scaleOf(s)
	local m = attr("MasterVolume", 1)
	local n = s.Name:lower()
	if n:find("crate") then return m * attr("CrateVolume", 1) end
	if s.Looped or n:find("music") then return m * attr("MusicVolume", 0.5) * 2 end
	return m
end
local function apply(s)
	if not base[s] then base[s] = s.Volume end
	s.Volume = base[s] * scaleOf(s)
end
local function watch(root)
	for _, d in root:GetDescendants() do
		if d:IsA("Sound") then apply(d) end
	end
	root.DescendantAdded:Connect(function(d)
		if d:IsA("Sound") then apply(d) end
	end)
end
watch(workspace)
watch(SoundService)
for _, n in {"MasterVolume", "MusicVolume", "CrateVolume"} do
	lp:GetAttributeChangedSignal(n):Connect(function()
		for s in base do
			if s.Parent then apply(s) end
		end
	end)
end
