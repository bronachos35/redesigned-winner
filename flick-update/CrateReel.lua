local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TS = game:GetService("TweenService")
local lp = Players.LocalPlayer
local rgb, ud = Color3.fromRGB, UDim2.new
local YELLOW, WHITE, DIM = rgb(255, 232, 60), rgb(255, 255, 255), rgb(150, 162, 190)
local NAVY, CARD, INK = rgb(12, 18, 36), rgb(24, 34, 64), rgb(8, 12, 26)
local GOOD, BAD = rgb(110, 230, 140), rgb(255, 100, 90)
local TIER = {COMMON = rgb(180, 190, 210), UNCOMMON = rgb(110, 230, 140), RARE = rgb(80, 160, 255), EPIC = rgb(190, 100, 255), LEGENDARY = rgb(255, 200, 40)}

local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function text(parent, props)
	props.BackgroundTransparency, props.Font, props.TextStrokeTransparency = 1, Enum.Font.Arcade, 0
	props.TextColor3 = props.TextColor3 or WHITE
	return mk("TextLabel", props, parent)
end
local function button(parent, props)
	props.AutoButtonColor, props.BorderSizePixel, props.Font = false, 0, Enum.Font.Arcade
	props.TextColor3 = props.TextColor3 or INK
	return mk("TextButton", props, parent)
end

local gui = mk("ScreenGui", {Name = "FlickReel", ResetOnSpawn = false, DisplayOrder = 23}, lp:WaitForChild("PlayerGui"))
local playEv = mk("BindableEvent", {Name = "CrateReelPlay"}, RS)
local doneEv = mk("BindableEvent", {Name = "CrateReelDone"}, RS)
local panel = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = ud(0.5, 0, 0.5, 0), Size = ud(0.92, 0, 0.84, 0), BackgroundTransparency = 1, Visible = false}, gui)
mk("UISizeConstraint", {MaxSize = Vector2.new(640, 380)}, panel)
local reel = mk("Frame", {BackgroundColor3 = NAVY, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 5}, panel)
local clip = mk("Frame", {BackgroundColor3 = INK, BorderSizePixel = 0, ClipsDescendants = true, AnchorPoint = Vector2.new(0, 0.5), Position = ud(0, 10, 0.4, 0), Size = ud(1, -20, 0, 116), ZIndex = 5}, reel)
local strip = mk("Frame", {BackgroundTransparency = 1, Size = UDim2.fromOffset(10, 116), ZIndex = 5}, clip)
mk("Frame", {BackgroundColor3 = YELLOW, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = ud(0.5, 0, 0, 0), Size = UDim2.fromOffset(4, 116), ZIndex = 8}, clip)
local resultLabel = text(reel, {Text = "", TextSize = 28, AnchorPoint = Vector2.new(0.5, 0), Position = ud(0.5, 0, 0.4, 70), Size = ud(1, -20, 0, 34), ZIndex = 6})
local subLabel = text(reel, {Text = "", TextSize = 18, AnchorPoint = Vector2.new(0.5, 0), Position = ud(0.5, 0, 0.4, 104), Size = ud(1, -20, 0, 24), TextColor3 = DIM, ZIndex = 6})
local equipBtn = button(reel, {Text = "EQUIP", TextSize = 20, AnchorPoint = Vector2.new(1, 1), Position = ud(0.5, -6, 1, -12), Size = UDim2.fromOffset(120, 40), BackgroundColor3 = GOOD, Visible = false, ZIndex = 6})
local doneBtn = button(reel, {Text = "DONE", TextSize = 20, AnchorPoint = Vector2.new(0, 1), Position = ud(0.5, 6, 1, -12), Size = UDim2.fromOffset(120, 40), BackgroundColor3 = YELLOW, Visible = false, ZIndex = 6})

local lastWin
local function itemCard(item, tier, x)
	local f = mk("Frame", {BackgroundColor3 = CARD, BorderSizePixel = 0, Position = UDim2.fromOffset(x, 8), Size = UDim2.fromOffset(100, 100), ZIndex = 5}, strip)
	mk("UIStroke", {Thickness = 2, Color = TIER[tier] or WHITE}, f)
	local cols = if item and typeof(item.colors) == "table" then item.colors else {WHITE}
	if item and (item.cat == "sniper" or item.cat == "skin") then
		for i, c in cols do
			mk("Frame", {BackgroundColor3 = c, BorderSizePixel = 0, Position = UDim2.fromOffset(12 + (i - 1) * 26, 10), Size = UDim2.fromOffset(22, 50), ZIndex = 5}, f)
		end
	elseif item and item.cat == "tracer" then
		mk("Frame", {BackgroundColor3 = cols[1], BorderSizePixel = 0, Position = UDim2.fromOffset(10, 32), Size = UDim2.fromOffset(80, 6), Rotation = -20, ZIndex = 5}, f)
	elseif item then
		text(f, {Text = item.icon or "?", TextSize = 38, TextColor3 = cols[1], Position = UDim2.fromOffset(0, 6), Size = UDim2.fromOffset(100, 56), ZIndex = 5})
	end
	text(f, {Text = string.upper(if item then item.name else "?"), TextSize = 13, Position = UDim2.fromOffset(2, 68), Size = UDim2.fromOffset(96, 26), TextWrapped = true, TextColor3 = TIER[tier] or WHITE, ZIndex = 5})
end

local function play(res, pool)
	for _, c in strip:GetChildren() do c:Destroy() end
	local winIndex = 34
	for i = 1, 40 do
		if i == winIndex then
			itemCard(res.item, res.tier, (i - 1) * 106)
		else
			local p = pool[math.random(1, math.max(#pool, 1))] or {tier = res.tier}
			itemCard(p.item, p.tier, (i - 1) * 106)
		end
	end
	strip.Size = UDim2.fromOffset(40 * 106, 116)
	strip.Position = UDim2.fromOffset(0, 0)
	resultLabel.Text, subLabel.Text = "", ""
	equipBtn.Visible, doneBtn.Visible, reel.Visible = false, false, true
	RunService.RenderStepped:Wait()
	local width = clip.AbsoluteSize.X
	if width <= 0 then width = panel.AbsoluteSize.X - 20 end
	local half = width / 2
	local target = half - ((winIndex - 1) * 106 + 50) + math.random(-30, 30)
	local tw = TS:Create(strip, TweenInfo.new(4.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.fromOffset(target, 0)})
	tw:Play()
	local finished = false
	tw.Completed:Once(function() finished = true end)
	local t0 = os.clock()
	while not finished and os.clock() - t0 < 6 do task.wait(0.1) end
	local color = TIER[res.tier] or WHITE
	resultLabel.Text, resultLabel.TextColor3 = res.tier .. ": " .. string.upper(res.name), color
	if res.dup then
		subLabel.Text = "DUPLICATE - REFUNDED $" .. res.refund
	else
		subLabel.Text = "NEW ITEM UNLOCKED"
		lastWin = res
		equipBtn.Visible = true
	end
	doneBtn.Visible = true
end
equipBtn.Activated:Connect(function()
	local rf = RS:FindFirstChild("ShopRF")
	if lastWin and rf then
		pcall(function() return rf:InvokeServer("equip", lastWin.cat, lastWin.id) end)
		equipBtn.Visible = false
		subLabel.Text = "EQUIPPED"
	end
end)
doneBtn.Activated:Connect(function()
	reel.Visible, panel.Visible = false, false
	doneEv:Fire()
end)
playEv.Event:Connect(function(res, pool)
	panel.Visible = true
	lp:SetAttribute("ReelShown", os.clock())
	local ok, err = pcall(play, res, pool)
	if not ok then
		warn("CrateReel: " .. tostring(err))
		reel.Visible = true
		resultLabel.Text, resultLabel.TextColor3 = tostring(res.tier) .. ": " .. string.upper(tostring(res.name)), TIER[res.tier] or WHITE
		subLabel.Text = if res.dup then "DUPLICATE - REFUNDED $" .. tostring(res.refund) else "NEW ITEM UNLOCKED"
		doneBtn.Visible = true
	end
end)
