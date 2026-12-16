local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")
local rgb, ud = Color3.fromRGB, UDim2.new

local reg, states, proxies = {}, {}, {}
local selected, dragging, editing = nil, nil, false

local function mk(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function stateOf(name)
	if not states[name] then states[name] = {dx = 0, dy = 0, scale = 1, op = 1, hide = false} end
	return states[name]
end

local function parse(str)
	states = {}
	for entry in string.gmatch(str, "[^;]+") do
		local name, rest = string.match(entry, "^([%w_]+)=(.+)$")
		local v = {}
		if rest then
			for n in string.gmatch(rest, "[^,]+") do table.insert(v, tonumber(n)) end
		end
		if name and #v >= 5 then
			states[name] = {dx = v[1], dy = v[2], scale = math.clamp(v[3], 0.5, 2), op = math.clamp(v[4], 0.1, 1), hide = v[5] == 1}
		end
	end
end
local function serialize()
	local out = {}
	for name, s in states do
		if s.dx ~= 0 or s.dy ~= 0 or s.scale ~= 1 or s.op ~= 1 or s.hide then
			table.insert(out, string.format("%s=%d,%d,%.2f,%.2f,%d", name, s.dx, s.dy, s.scale, s.op, if s.hide then 1 else 0))
		end
	end
	return table.concat(out, ";")
end

local function scan()
	for _, d in pg:GetDescendants() do
		local name = d:IsA("GuiButton") and d:GetAttribute("LayoutName")
		if name and not reg[d] then
			reg[d] = {name = name, base = d.Position, scale = mk("UIScale", {}, d)}
		end
	end
end
local function apply(b, r)
	local s = stateOf(r.name)
	b.Position = r.base + UDim2.fromOffset(if s.hide then s.dx + 6000 else s.dx, s.dy)
	r.scale.Scale = s.scale
end
local function applyAll()
	for b, r in reg do
		if b.Parent then apply(b, r) end
	end
end

local gui = mk("ScreenGui", {Name = "LayoutEditor", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Enabled = false}, pg)
local dim = mk("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0, Active = true}, gui)
for i = 1, 9 do
	mk("Frame", {Position = UDim2.fromScale(i / 10, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = rgb(255, 255, 255), BackgroundTransparency = 0.9, BorderSizePixel = 0}, dim)
end
for i = 1, 4 do
	mk("Frame", {Position = UDim2.fromScale(0, i / 5), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = rgb(255, 255, 255), BackgroundTransparency = 0.9, BorderSizePixel = 0}, dim)
end
local bar = mk("Frame", {ZIndex = 10, AnchorPoint = Vector2.new(0.5, 0), Position = ud(0.5, 0, 0, 8), Size = UDim2.fromOffset(640, 42), BackgroundColor3 = rgb(37, 35, 49), BorderSizePixel = 0}, gui)
mk("UICorner", {CornerRadius = UDim.new(0, 6)}, bar)
mk("UIScale", {Scale = 1}, bar)
mk("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, bar)
mk("UIPadding", {PaddingLeft = UDim.new(0, 6)}, bar)
local hint = mk("TextLabel", {ZIndex = 10, AnchorPoint = Vector2.new(0.5, 0), Position = ud(0.5, 0, 0, 56), Size = UDim2.fromOffset(640, 18), BackgroundTransparency = 1, Font = Enum.Font.Montserrat, TextSize = 12, TextColor3 = rgb(197, 195, 208), Text = "Drag buttons to move them. Tap one to change its size or opacity, or hide it."}, gui)
local order = 0
local function tbtn(text, w, color, fn)
	order += 1
	local b = mk("TextButton", {ZIndex = 11, LayoutOrder = order, Size = UDim2.fromOffset(w, 30), BackgroundColor3 = color, BorderSizePixel = 0, Font = Enum.Font.Arcade, TextSize = 13, Text = text, TextColor3 = rgb(255, 255, 255), AutoButtonColor = true}, bar)
	mk("UICorner", {CornerRadius = UDim.new(0, 4)}, b)
	b.Activated:Connect(fn)
	return b
end
local GREY = rgb(65, 62, 85)
local info = mk("TextLabel", {ZIndex = 11, LayoutOrder = 0, Size = UDim2.fromOffset(120, 30), BackgroundTransparency = 1, Font = Enum.Font.Arcade, TextSize = 12, TextColor3 = rgb(255, 255, 255), Text = "Tap a button", TextWrapped = true}, bar)

local refreshProxies
local function refreshInfo()
	local s = selected and stateOf(selected)
	info.Text = if s then string.format("%s  %d%%  op %d%%", selected, s.scale * 100 + 0.5, s.op * 100 + 0.5) else "Tap a button"
	for name, p in proxies do
		p.frame.UIStroke.Enabled = name == selected
		p.frame.BackgroundTransparency = if stateOf(name).hide then 0.8 else 0.3
	end
end
local function change(field, delta, lo, hi)
	if not selected then return end
	local s = stateOf(selected)
	s[field] = math.clamp(math.floor((s[field] + delta) * 100 + 0.5) / 100, lo, hi)
	applyAll()
	refreshProxies()
end
tbtn("-", 28, GREY, function() change("scale", -0.1, 0.5, 2) end)
tbtn("+", 28, GREY, function() change("scale", 0.1, 0.5, 2) end)
tbtn("OP-", 38, GREY, function() change("op", -0.1, 0.1, 1) end)
tbtn("OP+", 38, GREY, function() change("op", 0.1, 0.1, 1) end)
tbtn("Hide", 50, GREY, function()
	if selected then
		local s = stateOf(selected)
		s.hide = not s.hide
		applyAll()
		refreshProxies()
	end
end)
tbtn("Reset", 56, rgb(253, 125, 53), function()
	states = {}
	applyAll()
	refreshProxies()
end)
local function close()
	editing, gui.Enabled, selected, dragging = false, false, nil, nil
	lp:SetAttribute("LayoutEdit", false)
end
tbtn("X", 32, rgb(221, 31, 37), function()
	parse(tostring(lp:GetAttribute("BtnLayout") or ""))
	applyAll()
	close()
end)
tbtn("Save", 56, rgb(42, 169, 60), function()
	local str = serialize()
	lp:SetAttribute("BtnLayout", str)
	task.spawn(function()
		local remote = RS:WaitForChild("SaveSettings", 10)
		local t0 = os.clock()
		while lp:GetAttribute("SettingsLoaded") ~= true and os.clock() - t0 < 10 do task.wait(0.25) end
		if remote then
			remote:FireServer({BtnLayout = str})
			task.wait(1)
			remote:FireServer({BtnLayout = str})
		end
	end)
	close()
end)

function refreshProxies()
	for _, p in proxies do p.frame:Destroy() end
	proxies = {}
	for b, r in reg do
		local parent = b.Parent
		if parent and parent:IsA("GuiBase2d") then
			local s = stateOf(r.name)
			local size = Vector2.new(b.Size.X.Offset, b.Size.Y.Offset) * s.scale
			local ps = parent.AbsoluteSize
			local p0 = parent.AbsolutePosition
			local px = p0.X + r.base.X.Scale * ps.X + r.base.X.Offset + s.dx
			local py = p0.Y + r.base.Y.Scale * ps.Y + r.base.Y.Offset + s.dy
			local cx, cy = px + (0.5 - b.AnchorPoint.X) * size.X, py + (0.5 - b.AnchorPoint.Y) * size.Y
			local f = mk("TextButton", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = rgb(28, 27, 37), Font = Enum.Font.Arcade, TextSize = 13, Text = r.name, TextColor3 = rgb(255, 255, 255), AutoButtonColor = false, BorderSizePixel = 0}, gui)
			mk("UICorner", {CornerRadius = UDim.new(0.5, 0)}, f)
			mk("UIStroke", {Color = rgb(253, 219, 63), Thickness = 3, Enabled = false}, f)
			f.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
					selected = r.name
					dragging = {input = input, start = input.Position, dx = s.dx, dy = s.dy, state = s, cx = cx, cy = cy}
					refreshInfo()
				end
			end)
			proxies[r.name] = {frame = f}
		end
	end
	refreshInfo()
end

UIS.InputChanged:Connect(function(input)
	if not dragging then return end
	if input == dragging.input or (dragging.input.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
		local d = input.Position - dragging.start
		local size = gui.AbsoluteSize
		local dX = math.clamp(d.X, 24 - dragging.cx, size.X - 24 - dragging.cx)
		local dY = math.clamp(d.Y, 24 - dragging.cy, size.Y - 24 - dragging.cy)
		dragging.state.dx, dragging.state.dy = math.floor(dragging.dx + dX), math.floor(dragging.dy + dY)
		local p = selected and proxies[selected]
		if p then p.frame.Position = UDim2.fromOffset(dragging.cx + dX, dragging.cy + dY) end
	end
end)
UIS.InputEnded:Connect(function(input)
	if dragging and input == dragging.input then
		dragging = nil
		applyAll()
		refreshProxies()
	end
end)

lp:GetAttributeChangedSignal("LayoutEdit"):Connect(function()
	if lp:GetAttribute("LayoutEdit") == true and not editing then
		editing = true
		scan()
		applyAll()
		gui.Enabled = true
		refreshProxies()
	end
end)
lp:GetAttributeChangedSignal("BtnLayout"):Connect(function()
	if not editing then
		parse(tostring(lp:GetAttribute("BtnLayout") or ""))
		applyAll()
	end
end)

local lastScan = 0
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	if now - lastScan > 2 then
		lastScan = now
		local before = next(reg)
		scan()
		if before == nil and next(reg) ~= nil then
			parse(tostring(lp:GetAttribute("BtnLayout") or ""))
		end
		applyAll()
	end
	for b, r in reg do
		if b.Parent then
			local op = stateOf(r.name).op
			b.BackgroundTransparency = 1 - (if b:GetAttribute("Faded") == true then 0.2 else 0.65) * op
			b.TextTransparency = 1 - op
			local st = b:FindFirstChildOfClass("UIStroke")
			if st then st.Transparency = 1 - 0.5 * op end
		end
	end
end)
