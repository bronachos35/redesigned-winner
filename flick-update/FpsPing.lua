local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local lp = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = "FpsPing", false, true, 9
gui.Parent = lp:WaitForChild("PlayerGui")
local label = Instance.new("TextLabel")
label.AnchorPoint, label.Position, label.Size = Vector2.new(0, 1), UDim2.new(0, 10, 1, -8), UDim2.fromOffset(160, 36)
label.BackgroundTransparency, label.Font, label.TextSize, label.TextColor3 = 1, Enum.Font.Arcade, 14, Color3.new(1, 1, 1)
label.TextStrokeTransparency, label.TextXAlignment, label.TextYAlignment, label.Visible = 0, Enum.TextXAlignment.Left, Enum.TextYAlignment.Bottom, false
label.Parent = gui

local frames, last = 0, os.clock()
RunService.RenderStepped:Connect(function()
	frames += 1
	local now = os.clock()
	if now - last < 0.5 then return end
	local on = lp:GetAttribute("ShowFps") == true
	label.Visible = on
	if on then
		label.Text = string.format("FPS %d\nPING %d ms", frames / (now - last) + 0.5, lp:GetNetworkPing() * 1000)
	end
	frames, last = 0, now
end)
