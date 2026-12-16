-- LocalScript in StarterPlayerScripts. Flick-style settings menu (Crosshair / Controls / Video / Sound / Game).
-- Every value is a player attribute named like its key; other scripts read them. SettingsServer saves them.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local lp = Players.LocalPlayer
local rgb, ud, fo, v2 = Color3.fromRGB, UDim2.new, UDim2.fromOffset, Vector2.new
local BG, PANEL, CARD, WELL, INK = rgb(20, 19, 25), rgb(37, 35, 49), rgb(28, 27, 37), rgb(21, 20, 26), rgb(19, 18, 24)
local GREY, BLUE = {rgb(65, 62, 85), rgb(103, 101, 119), rgb(47, 45, 61)}, {rgb(38, 131, 221), rgb(79, 156, 227), rgb(27, 92, 151)}
local RED, GREEN = {rgb(221, 31, 37), rgb(226, 73, 79), rgb(153, 25, 28)}, {rgb(42, 169, 60), rgb(82, 188, 98), rgb(31, 117, 43)}
local DESC, WHITE, BLACK = rgb(197, 195, 208), rgb(255, 255, 255), rgb(0, 0, 0)
local dataModule = RS:WaitForChild("SettingsData", 15)
if not dataModule then warn("[Settings] add the ModuleScript SettingsData to ReplicatedStorage") return end
local Data = require(dataModule)
local TABS, COLORS, DEF, defaultOf = Data.TABS, Data.COLORS, Data.DEF, Data.defaultOf

local function val(key)
	local v = lp:GetAttribute(key)
	return if typeof(v) == typeof(DEF[key]) then v else DEF[key]
end

local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function txt(parent, props)
	props.BackgroundTransparency, props.Font, props.TextStrokeTransparency = 1, Enum.Font.Arcade, 0
	props.TextColor3, props.TextSize = props.TextColor3 or WHITE, props.TextSize or 16
	return mk("TextLabel", props, parent)
end
local function button(parent, text, pal, size, pos, anchor)
	local b = mk("TextButton", {Text = "", AutoButtonColor = false, BorderSizePixel = 0, Size = size, Position = pos, AnchorPoint = anchor or v2(0, 0), BackgroundColor3 = pal[1]}, parent)
	mk("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = WELL, Thickness = 2}, b)
	local top = mk("Frame", {Size = ud(1, 0, 0, 3), BackgroundColor3 = pal[2], BorderSizePixel = 0, ZIndex = 2}, b)
	local bot = mk("Frame", {AnchorPoint = v2(0, 1), Position = ud(0, 0, 1, 0), Size = ud(1, 0, 0, 4), BackgroundColor3 = pal[3], BorderSizePixel = 0, ZIndex = 2}, b)
	local lab = txt(b, {Text = text, Size = ud(1, 0, 1, -2), ZIndex = 3})
	return b, lab, function(p) b.BackgroundColor3, top.BackgroundColor3, bot.BackgroundColor3 = p[1], p[2], p[3] end
end

-- state -----------------------------------------------------------------------
local touched, refreshers, drag = {}, {}, nil
local pending = false
local function commit()
	if pending then return end
	pending = true
	task.delay(0.7, function()
		pending = false
		local t0 = os.clock()
		while lp:GetAttribute("SettingsLoaded") ~= true and os.clock() - t0 < 25 do task.wait(0.5) end
		local remote = RS:FindFirstChild("SaveSettings")
		if not remote then return end
		local values = {}
		for key in touched do values[key] = lp:GetAttribute(key) end
		remote:FireServer(values)
	end)
end
local function put(key, v)
	touched[key] = true
	lp:SetAttribute(key, v)
	commit()
end
local function refresh()
	for _, f in refreshers do f() end
end

-- ui shell ---------------------------------------------------------------------
local pg = lp:WaitForChild("PlayerGui")
local btnGui = mk("ScreenGui", {Name = "SettingsButton", ResetOnSpawn = false, DisplayOrder = 20}, pg)
local openBtn = mk("TextButton", {Text = "SETTINGS", Font = Enum.Font.Arcade, TextSize = 18, TextColor3 = rgb(8, 12, 26), AutoButtonColor = false, BorderSizePixel = 0, Position = ud(0, 14, 0, 22), Size = fo(100, 34), BackgroundColor3 = rgb(90, 220, 255)}, btnGui)
mk("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 2, Color = BLACK}, openBtn)
local gui = mk("ScreenGui", {Name = "SettingsHud", ResetOnSpawn = false, DisplayOrder = 21, IgnoreGuiInset = true}, pg)
local shell = mk("Frame", {Size = ud(1, 0, 1, 0), BackgroundColor3 = BG, BorderSizePixel = 0, Visible = false, Active = true}, gui)
local root = mk("Frame", {AnchorPoint = v2(0.5, 0.5), Position = ud(0.5, 0, 0.5, 0), Size = fo(926, 428), BackgroundTransparency = 1}, shell)
local uiScale = mk("UIScale", {}, root)
local function fit()
	local s = gui.AbsoluteSize
	uiScale.Scale = math.max(0.3, math.min(s.X / 926, s.Y / 428))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()
local panel = mk("Frame", {Position = fo(55, 61), Size = fo(815, 363), BackgroundColor3 = PANEL, BorderSizePixel = 0}, root)
local status = txt(root, {Text = "", TextSize = 8, TextColor3 = rgb(255, 150, 120), Position = fo(55, 424), Size = fo(400, 4), TextXAlignment = Enum.TextXAlignment.Left})

local function setOpen(on)
	shell.Visible = on
	if on then
		lp:SetAttribute("OpenPanel", "Settings")
		refresh()
	elseif lp:GetAttribute("OpenPanel") == "Settings" then
		lp:SetAttribute("OpenPanel", "")
	end
end
openBtn.Activated:Connect(function() setOpen(not shell.Visible) end)
lp:GetAttributeChangedSignal("OpenPanel"):Connect(function()
	if lp:GetAttribute("OpenPanel") ~= "Settings" then shell.Visible = false end
end)

-- rows ---------------------------------------------------------------------------
local function fmt(it, v)
	if it[4] == "p" then return math.floor(v * 100 + 0.5) .. "%" end
	if it[4] == "d" then return string.format("%.2f", v) end
	return tostring(math.floor(v + 0.5))
end
local function slider(c, it, scroll)
	local box = mk("Frame", {AnchorPoint = v2(1, 0.5), Position = ud(1, -8, 0.5, 0), Size = fo(67, 38), BackgroundColor3 = INK, BorderSizePixel = 0}, c)
	local vt = txt(box, {Size = ud(1, 0, 1, 0)})
	local track = mk("Frame", {AnchorPoint = v2(1, 0.5), Position = ud(1, -86, 0.5, 0), Size = fo(126, 5), BackgroundColor3 = INK, BorderSizePixel = 0}, c)
	local fill = mk("Frame", {Size = ud(0.5, 0, 1, 0), BackgroundColor3 = BLUE[1], BorderSizePixel = 0}, track)
	local knob = mk("Frame", {AnchorPoint = v2(0.5, 0.5), Position = ud(0.5, 0, 0.5, 0), Size = fo(15, 15), BackgroundColor3 = WHITE, BorderSizePixel = 0}, track)
	local hit = mk("TextButton", {Text = "", BackgroundTransparency = 1, Position = fo(-8, -14), Size = ud(1, 16, 1, 28)}, track)
	table.insert(refreshers, function()
		local v = val(it[1])
		local a = math.clamp((v - it[5]) / (it[6] - it[5]), 0, 1)
		fill.Size, knob.Position, vt.Text = ud(a, 0, 1, 0), ud(a, 0, 0.5, 0), fmt(it, v)
	end)
	local function at(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local v = math.floor((it[5] + a * (it[6] - it[5])) / it[7] + 0.5) * it[7]
		put(it[1], math.clamp(math.floor(v * 1000 + 0.5) / 1000, it[5], it[6]))
	end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			drag = {input = i, at = at, scroll = scroll}
			if scroll then scroll.ScrollingEnabled = false end
			at(i.Position.X)
		end
	end)
end
local function toggle(c, it)
	local b, lab, paint = button(c, "", GREY, fo(142, 33), ud(1, -8, 0.5, 0), v2(1, 0.5))
	table.insert(refreshers, function()
		local on = val(it[1])
		lab.Text = if on then "On" else "Off"
		paint(if on then BLUE else GREY)
	end)
	b.Activated:Connect(function() put(it[1], not val(it[1])) end)
end
local function cycle(c, it)
	local b, lab, paint = button(c, "", BLUE, fo(142, 33), ud(1, -8, 0.5, 0), v2(1, 0.5))
	table.insert(refreshers, function() lab.Text = val(it[1]) end)
	b.Activated:Connect(function()
		local i = table.find(it[5], val(it[1])) or 1
		put(it[1], it[5][i % #it[5] + 1])
	end)
end
local function swatches(c, it)
	local list = {}
	for i, name in it[5] do
		local b = mk("TextButton", {Text = "", AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = COLORS[name], AnchorPoint = v2(1, 0.5), Position = ud(1, -8 - (#it[5] - i) * 29, 0.5, 0), Size = fo(23, 23)}, c)
		local st = mk("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = WHITE, Thickness = 2, Enabled = false}, b)
		b.Activated:Connect(function() put(it[1], name) end)
		list[name] = {b, st}
	end
	table.insert(refreshers, function()
		for name, p in list do
			local on = val(it[1]) == name
			p[1].Size, p[2].Enabled = if on then fo(29, 29) else fo(23, 23), on
		end
	end)
end
local function editLayout(c)
	local b = button(c, "Edit layout", GREEN, fo(142, 33), ud(1, -8, 0.5, 0), v2(1, 0.5))
	b.Activated:Connect(function()
		setOpen(false)
		lp:SetAttribute("LayoutEdit", true)
	end)
end
local KIND = {n = slider, d = slider, p = slider, b = toggle, c = cycle, s = swatches, e = editLayout}
local order = 0
local function card(parent, it, w, scroll)
	order += 1
	local c = mk("Frame", {LayoutOrder = order, Size = fo(w, 66), BackgroundColor3 = CARD, BorderSizePixel = 0}, parent)
	mk("UIStroke", {Color = WELL, Thickness = 2}, c)
	txt(c, {Text = it[2], Position = fo(10, 8), Size = fo(190, 18), TextXAlignment = Enum.TextXAlignment.Left})
	mk("TextLabel", {BackgroundTransparency = 1, Font = Enum.Font.Montserrat, TextSize = 10, TextColor3 = DESC, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = it[3], Position = fo(10, 29), Size = fo(if w > 450 then 300 else 150, 34)}, c)
	KIND[it[4]](c, it, scroll)
	return c
end

-- tabs -----------------------------------------------------------------------------
local pages, tabButtons, activeTab = {}, {}, 1
local function resetTab()
	for _, it in TABS[activeTab][2] do
		if it[4] ~= "e" then put(it[1], defaultOf(it)) end
	end
	refresh()
end
local function resetCell(parent)
	order += 1
	local cell = mk("Frame", {LayoutOrder = order, BackgroundTransparency = 1, Size = fo(384, 66)}, parent)
	local b = button(cell, "Reset this tab", GREY, fo(160, 32), ud(1, -3, 0.5, 0), v2(1, 0.5))
	b.Activated:Connect(resetTab)
	return cell
end
local function select(i)
	activeTab = i
	for k, p in pages do
		p.Visible = k == i
		tabButtons[k][3](if k == i then BLUE else GREY)
	end
end
for i, tab in TABS do
	local tb, _, paint = button(root, tab[1], GREY, fo(96, 38), fo(219 + (i - 1) * 102, 10))
	tabButtons[i] = {tb, nil, paint}
	tb.Activated:Connect(function() select(i) end)
	local page = mk("Frame", {BackgroundTransparency = 1, Size = ud(1, 0, 1, 0), Visible = false}, panel)
	pages[i] = page
	if i == 1 then
		local left = mk("Frame", {Name = "PreviewHost", Position = fo(10, 9), Size = fo(249, 345), BackgroundColor3 = CARD, BorderSizePixel = 0}, page)
		mk("UIStroke", {Color = WELL, Thickness = 2}, left)
		local scroll = mk("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, Position = fo(265, 12), Size = fo(540, 339), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = GREY[2]}, page)
		mk("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, scroll)
		for _, it in tab[2] do card(scroll, it, 525, scroll) end
		resetCell(scroll).Size = fo(525, 66)
	else
		local grid = mk("Frame", {BackgroundTransparency = 1, Position = fo(22, 6), Size = fo(771, 350)}, page)
		mk("UIGridLayout", {CellSize = fo(384, 66), CellPadding = fo(3, 5), FillDirectionMaxCells = 2, SortOrder = Enum.SortOrder.LayoutOrder}, grid)
		for _, it in tab[2] do card(grid, it, 384) end
		resetCell(grid)
	end
end
local exitBtn = button(root, "Exit", RED, fo(81, 38), fo(790, 10))
exitBtn.Activated:Connect(function() setOpen(false) end)

-- slider dragging (one handler for all sliders) ----------------------------------
UIS.InputChanged:Connect(function(i)
	if drag and (i == drag.input or (drag.input.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement)) then
		drag.at(i.Position.X)
	end
end)
UIS.InputEnded:Connect(function(i)
	if drag and (i == drag.input or (drag.input.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseButton1)) then
		if drag.scroll then drag.scroll.ScrollingEnabled = true end
		drag = nil
	end
end)

-- load saved values (also the ones the server published before this script started) ---
for _, tab in TABS do
	for _, it in tab[2] do
		local key, def = it[1], defaultOf(it)
		local sv = lp:GetAttribute("Saved" .. key)
		lp:SetAttribute(key, if typeof(sv) == typeof(def) then sv else def)
		lp:GetAttributeChangedSignal("Saved" .. key):Connect(function()
			local s = lp:GetAttribute("Saved" .. key)
			if not touched[key] and typeof(s) == typeof(def) then lp:SetAttribute(key, s) end
		end)
		lp:GetAttributeChangedSignal(key):Connect(refresh)
	end
end
select(1)
refresh()
task.spawn(function()
	if not RS:WaitForChild("SaveSettings", 20) then status.Text = "Settings are not saved: add SettingsServer to ServerScriptService" end
end)
