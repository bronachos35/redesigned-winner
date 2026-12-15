local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local lp = Players.LocalPlayer
local rgb = Color3.fromRGB

local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end

local gui = mk("ScreenGui", {Name = "ReloadHud", ResetOnSpawn = false, DisplayOrder = 8, IgnoreGuiInset = true}, lp:WaitForChild("PlayerGui"))
local track = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.567), Size = UDim2.fromScale(0.052, 0.017), BackgroundColor3 = rgb(40, 46, 60), BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false}, gui)
mk("UISizeConstraint", {MinSize = Vector2.new(40, 6)}, track)
mk("UIStroke", {Color = rgb(190, 195, 205), Thickness = 1, Transparency = 0.2}, track)
local fill = mk("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = rgb(255, 255, 255), BorderSizePixel = 0}, track)

RunService.RenderStepped:Connect(function()
	local p = lp:GetAttribute("ReloadP")
	local on = typeof(p) == "number" and p >= 0 and p < 1
	track.Visible = on
	if on then
		fill.Size = UDim2.fromScale(math.clamp((p - 0.3) / 0.7, 0, 1), 1)
	end
end)
