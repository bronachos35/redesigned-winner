local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local rgb, ud = Color3.fromRGB, UDim2.new
local YELLOW, WHITE, DIM = rgb(255, 232, 60), rgb(255, 255, 255), rgb(150, 162, 190)
local NAVY, CARD, INK = rgb(12, 18, 36), rgb(24, 34, 64), rgb(8, 12, 26)
local GOOD, BAD = rgb(110, 230, 140), rgb(255, 100, 90)
local TIER = {COMMON = rgb(180, 190, 210), UNCOMMON = rgb(110, 230, 140), RARE = rgb(80, 160, 255), EPIC = rgb(190, 100, 255), LEGENDARY = rgb(255, 200, 40)}
local BOX = {Rifle = rgb(200, 150, 60), Tracer = rgb(60, 200, 240), KillFx = rgb(230, 80, 200)}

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

local gui = mk("ScreenGui", {Name = "FlickCrates", ResetOnSpawn = false, DisplayOrder = 22}, lp:WaitForChild("PlayerGui"))
local openBtn = button(gui, {Text = "CRATES", TextSize = 20, Position = ud(0, 14, 0, 102), Size = UDim2.fromOffset(100, 34), BackgroundColor3 = rgb(255, 140, 60)})
mk("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 2, Color = rgb(0, 0, 0)}, openBtn)
local panel = mk("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = ud(0.5, 0, 0.5, 0), Size = ud(0.92, 0, 0.84, 0), BackgroundColor3 = NAVY, BorderSizePixel = 0, Visible = false, ClipsDescendants = true}, gui)
mk("UIStroke", {Thickness = 3, Color = rgb(0, 0, 0)}, panel)
mk("UISizeConstraint", {MaxSize = Vector2.new(640, 380)}, panel)
text(panel, {Text = "CRATES", TextSize = 28, TextColor3 = YELLOW, Position = UDim2.fromOffset(14, 6), Size = UDim2.fromOffset(140, 34), TextXAlignment = Enum.TextXAlignment.Left})
local cashLabel = text(panel, {Text = "$: 0", TextSize = 24, TextColor3 = YELLOW, AnchorPoint = Vector2.new(1, 0), Position = ud(1, -62, 0, 8), Size = UDim2.fromOffset(120, 30), TextXAlignment = Enum.TextXAlignment.Right})
local closeBtn = button(panel, {Text = "X", TextSize = 22, AnchorPoint = Vector2.new(1, 0), Position = ud(1, -10, 0, 8), Size = UDim2.fromOffset(40, 30), BackgroundColor3 = rgb(230, 70, 70), TextColor3 = WHITE})
local row = mk("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 46), Size = ud(1, -20, 0, 100)}, panel)
mk("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8)}, row)
local oddsBox = mk("ScrollingFrame", {BackgroundColor3 = INK, BorderSizePixel = 0, Position = UDim2.fromOffset(10, 154), Size = ud(1, -170, 1, -190), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4}, panel)
mk("UIListLayout", {Padding = UDim.new(0, 4)}, oddsBox)
mk("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, oddsBox)
local openCrate = button(panel, {Text = "OPEN", TextSize = 24, AnchorPoint = Vector2.new(1, 1), Position = ud(1, -10, 1, -36), Size = UDim2.fromOffset(140, 54), BackgroundColor3 = YELLOW})
mk("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 2, Color = rgb(0, 0, 0)}, openCrate)
local status = text(panel, {Text = "", TextSize = 16, TextColor3 = DIM, AnchorPoint = Vector2.new(0, 1), Position = ud(0, 12, 1, -6), Size = ud(1, -24, 0, 24), TextXAlignment = Enum.TextXAlignment.Left})

local crates, items, selected, busy, shopRF, crateRF = {}, {}, 1, false, nil, nil
local drawCards

local function say(msg, color)
	status.Text, status.TextColor3 = msg, color
end
local function drawBox(parent, color, z)
	mk("Frame", {BackgroundColor3 = color, BorderSizePixel = 0, Position = ud(0.5, -22, 0, 10), Size = UDim2.fromOffset(44, 30), ZIndex = z}, parent)
	mk("Frame", {BackgroundColor3 = rgb(0, 0, 0), BackgroundTransparency = 0.7, BorderSizePixel = 0, Position = ud(0.5, -22, 0, 10), Size = UDim2.fromOffset(44, 8), ZIndex = z}, parent)
	mk("Frame", {BackgroundColor3 = YELLOW, BorderSizePixel = 0, Position = ud(0.5, -4, 0, 10), Size = UDim2.fromOffset(8, 30), ZIndex = z}, parent)
end
local function showOdds()
	for _, c in oddsBox:GetChildren() do
		if c:IsA("TextLabel") then c:Destroy() end
	end
	local crate = crates[selected]
	if not crate then return end
	for i, t in crate.tiers do
		local names = {}
		for _, it in t.items do table.insert(names, it.name) end
		text(oddsBox, {Text = t.name .. " " .. t.chance .. "%: " .. table.concat(names, ", "), TextSize = 15, TextColor3 = TIER[t.name] or WHITE, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = ud(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = i}, oddsBox)
	end
	text(oddsBox, {Text = "Duplicates refund " .. math.floor(crate.refund * 100) .. "% of the item price.", TextSize = 14, TextColor3 = DIM, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = ud(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 99}, oddsBox)
	openCrate.Text = "OPEN $" .. crate.price
end
drawCards = function()
	for _, c in row:GetChildren() do
		if c:IsA("TextButton") then c:Destroy() end
	end
	for i, c in crates do
		local b = button(row, {Text = "", BackgroundColor3 = CARD, Size = UDim2.new(1 / math.max(#crates, 1), -6, 1, 0)})
		mk("UIStroke", {ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 2, Color = if i == selected then YELLOW else rgb(0, 0, 0)}, b)
		drawBox(b, BOX[c.id] or YELLOW, 2)
		text(b, {Text = c.name, TextSize = 15, Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 20), TextWrapped = true})
		text(b, {Text = "$" .. c.price, TextSize = 18, TextColor3 = YELLOW, Position = UDim2.fromOffset(0, 72), Size = UDim2.new(1, 0, 0, 22)})
		b.Activated:Connect(function()
			selected = i
			drawCards()
			showOdds()
		end)
	end
end

local token = 0
openCrate.Activated:Connect(function()
	local crate = crates[selected]
	if busy or not crate or not crateRF then return end
	if (lp:GetAttribute("Cash") or 0) < crate.price then
		say("Not enough cash", BAD)
		return
	end
	busy = true
	token += 1
	local mine = token
	say("Opening...", DIM)
	task.delay(25, function()
		if token == mine then busy = false end
	end)
	local function fail(msg)
		if token == mine then busy = false end
		say(msg, BAD)
	end
	local ok, res = pcall(function() return crateRF:InvokeServer("open", crate.id) end)
	if not (ok and typeof(res) == "table" and res.ok == true) then
		fail(if ok and typeof(res) == "table" and res.msg then res.msg else "No answer from the server")
		return
	end
	say("", DIM)
	local ok2, err = pcall(function()
		local pool = {}
		for _, tr in crate.tiers do
			for _, it in tr.items do table.insert(pool, {tier = tr.name, item = items[crate.cat .. ":" .. it.id]}) end
		end
		res.item = items[res.cat .. ":" .. res.id]
		local ev = RS:WaitForChild("CrateReelPlay", 3)
		if not ev then error("CrateReel script is missing") end
		local before = lp:GetAttribute("ReelShown")
		ev:Fire(res, pool)
		task.delay(1.5, function()
			if token == mine and busy and lp:GetAttribute("ReelShown") == before then
				fail("Won " .. tostring(res.name) .. " (" .. tostring(res.tier) .. "). The reel failed to start, check Output.")
			end
		end)
	end)
	if not ok2 then
		warn("CrateClient: " .. tostring(err))
		fail("Won " .. tostring(res.name) .. " (" .. tostring(res.tier) .. "). The reel failed: " .. tostring(err))
	end
end)

local function setOpen(v)
	if busy and not v then return end
	panel.Visible = v
	if v then
		lp:SetAttribute("OpenPanel", "Crates")
	elseif lp:GetAttribute("OpenPanel") == "Crates" then
		lp:SetAttribute("OpenPanel", "")
	end
end
openBtn.Activated:Connect(function() setOpen(not panel.Visible) end)
closeBtn.Activated:Connect(function() setOpen(false) end)
lp:GetAttributeChangedSignal("OpenPanel"):Connect(function()
	if lp:GetAttribute("OpenPanel") ~= "Crates" and not busy then panel.Visible = false end
end)
local function cash()
	cashLabel.Text = "$: " .. (lp:GetAttribute("Cash") or 0)
end
lp:GetAttributeChangedSignal("Cash"):Connect(cash)
cash()

task.spawn(function()
	local done = RS:WaitForChild("CrateReelDone", 30)
	if done then done.Event:Connect(function() busy = false end) end
	shopRF, crateRF = RS:WaitForChild("ShopRF", 30), RS:WaitForChild("CrateRF", 30)
	if not (shopRF and crateRF) then
		say("Crate server is not running (CrateServer in ServerScriptService)", BAD)
		return
	end
	for _ = 1, 8 do
		local ok, st = pcall(function() return shopRF:InvokeServer("state") end)
		local ok2, list = pcall(function() return crateRF:InvokeServer("info") end)
		if ok and ok2 and typeof(st) == "table" and typeof(st.catalog) == "table" and typeof(list) == "table" then
			for _, it in st.catalog do items[it.cat .. ":" .. it.id] = it end
			crates = list
			drawCards()
			showOdds()
			return
		end
		task.wait(1.5)
	end
	say("The crate server did not answer", BAD)
end)
