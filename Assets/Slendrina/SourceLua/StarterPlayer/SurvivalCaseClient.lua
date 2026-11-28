local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local package = ReplicatedStorage:WaitForChild("SurvivalUI")
local Items = require(package:WaitForChild("Items"))
local FX = require(package:WaitForChild("Presentation"))
local action = package:WaitForChild("InventoryAction")
local notice = package:WaitForChild("InventoryNotice")
local menuRoot = ReplicatedStorage:WaitForChild("SlendrinaMenu")
local Config = require(menuRoot:WaitForChild("Config"))
local Words = require(menuRoot:WaitForChild("Words"))
local inventory = player:WaitForChild("SurvivalInventory")
local IMG = Config.Images
local WHITE, GREY, RED = Config.White, Config.Grey, Config.Red
local CARD = Config.NavyCard
local FONT = Config.Font
local CELL = 78
local GW, GH = Items.GridW, Items.GridH

local function img(k)
	local v = IMG[k]
	if type(v) ~= "string" or v == "" or string.find(v, "__", 1, true) then
		return ""
	end
	return v
end
local function make(class, parent, props)
	local item = Instance.new(class)
	for k, v in props do
		item[k] = v
	end
	item.Parent = parent
	return item
end
local function label(parent, name, text, x, y, w, h, size, color, align)
	return make("TextLabel", parent, {
		Name = name,
		Text = text,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1,
		FontFace = FONT,
		TextSize = size,
		TextColor3 = color or WHITE,
		TextXAlignment = align or Enum.TextXAlignment.Left,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
end

local toggle = playerGui:FindFirstChild("SurvivalCaseToggle") or make("BindableEvent", playerGui, { Name = "SurvivalCaseToggle" })
local gui = make("ScreenGui", playerGui, { Name = "SurvivalCase", ResetOnSpawn = false, IgnoreGuiInset = false, DisplayOrder = 25, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
local shade = make("Frame", gui, { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), BackgroundTransparency = 1, Visible = false, BorderSizePixel = 0 })
local grain = make("ImageLabel", gui, { Name = "Scratches", Image = img("Scratch"), Size = UDim2.new(1, 1024, 1, 576), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(1024, 576), ImageTransparency = 1, Visible = false })
local root = make("CanvasGroup", gui, { Name = "Case", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(940, 520), BackgroundTransparency = 1 })
local scale = make("UIScale", root, { Scale = 1 })
local frameArt = make("Frame", root, { Name = "ChalkFrame", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 10, 12), BackgroundTransparency = 0.25, BorderSizePixel = 0 })
make("UICorner", frameArt, { CornerRadius = UDim.new(0, 10) })
make("UIStroke", frameArt, { Color = Color3.fromRGB(150, 148, 156), Thickness = 1, Transparency = 0.45 })
shade.Visible = false
shade.BackgroundTransparency = 1
local title = label(root, "Title", "Inventory", 48, 30, 300, 50, 38)
local logo = make("ImageLabel", root, { Name = "Logo", Image = img("LogoSlendrina"), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(892, 34), Size = UDim2.fromOffset(230, 34), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit })
local function rule(y)
	local r = make("ImageLabel", root, { Name = "ChalkRule", Image = img("PanelLines"), ImageRectOffset = Vector2.new(0, 0), ImageRectSize = Vector2.new(1024, 7), Position = UDim2.fromOffset(48, y), Size = UDim2.fromOffset(844, 5), BackgroundTransparency = 1 })
	if r.Image == "" then
		r.BackgroundTransparency = 0.4
		r.BackgroundColor3 = WHITE
	end
end
rule(88)
rule(440)
local grid = make("Frame", root, { Name = "Grid", Position = UDim2.fromOffset(52, 110), Size = UDim2.fromOffset(CELL * GW, CELL * GH), BackgroundColor3 = Color3.fromRGB(8, 8, 10), BackgroundTransparency = 0.2, BorderSizePixel = 0 })
make("UIStroke", grid, { Color = WHITE, Transparency = 0.55, Thickness = 2 })
for x = 1, GW do
	for y = 1, GH do
		local c = make("Frame", grid, { Name = "Cell", Position = UDim2.fromOffset((x - 1) * CELL, (y - 1) * CELL), Size = UDim2.fromOffset(CELL, CELL), BackgroundTransparency = 1 })
		make("UIStroke", c, { Color = WHITE, Transparency = 0.86, Thickness = 1 })
	end
end
local ghost = make("Frame", grid, { Name = "Ghost", BackgroundColor3 = Color3.fromRGB(90, 160, 90), BackgroundTransparency = 0.6, BorderSizePixel = 0, Visible = false, ZIndex = 4 })
local cursor = make("Frame", grid, { Name = "Cursor", Size = UDim2.fromOffset(CELL, CELL), BackgroundTransparency = 1, ZIndex = 6 })
local cursorBorder = make("ImageLabel", cursor, { Image = img("CardBorder"), ImageColor3 = RED, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 10, 1, 10), BackgroundTransparency = 1, ZIndex = 6 })
if cursorBorder.Image == "" then
	make("UIStroke", cursor, { Color = RED, Thickness = 3 })
end
local infoX = 52 + CELL * GW + 40
local itemName = label(root, "ItemName", "", infoX, 112, 892 - infoX, 44, 32)
local itemSize = label(root, "ItemSize", "", infoX, 158, 892 - infoX, 26, 18, GREY)
local itemDesc = label(root, "ItemDescription", "", infoX, 196, 892 - infoX, 120, 20, GREY)
local capacity = label(root, "Capacity", "", infoX, 392, 892 - infoX, 30, 18, GREY)
local toastLabel = label(root, "Notice", "", 48, 450, 560, 28, 20, WHITE)
toastLabel.TextTransparency = 1
local prompts = make("Frame", root, { Name = "Prompts", Position = UDim2.fromOffset(48, 474), Size = UDim2.fromOffset(820, 34), BackgroundTransparency = 1 })
make("UIListLayout", prompts, { SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 22) })
local promptOrder = 0
local function prompt(key, text)
	promptOrder += 1
	local b = make("TextButton", prompts, { Name = text, LayoutOrder = promptOrder, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 34) })
	make("UIListLayout", b, { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6) })
	local k = make("TextLabel", b, { Name = "Key", Text = key, Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, FontFace = FONT, TextSize = 18, TextColor3 = WHITE })
	make("UIStroke", k, { Color = WHITE, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	make("UICorner", k, { CornerRadius = UDim.new(0, 6) })
	k.Visible = UIS.KeyboardEnabled or UIS.GamepadEnabled
	make("TextLabel", b, { Name = "Label", Text = text, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 34), BackgroundTransparency = 1, FontFace = FONT, TextSize = 24, TextColor3 = WHITE })
	return b
end
local movePrompt = prompt("E", "Move")
local rotatePrompt = prompt("R", "Rotate")
local usePrompt = prompt("F", "Use")
local dropPrompt = prompt("Q", "Drop")
local closePrompt = prompt("B", "Close")

local tiles = {}
local cx, cy = 1, 1
local carrying
local open = false
local controls
local busy = false
local savedPrompts = true

local function iconFor(def)
	local v = package:GetAttribute(def.Icon or "")
	return type(v) == "string" and v or ""
end
local function entryAt(x, y)
	for _, e in inventory:GetChildren() do
		local def = Items.Get(e.Value)
		local ex, ey = e:GetAttribute("X"), e:GetAttribute("Y")
		if def and ex and ey then
			local w, h = Items.Footprint(def, e:GetAttribute("Rot") or 0)
			if x >= ex and x < ex + w and y >= ey and y < ey + h then
				return e
			end
		end
	end
	return nil
end
local function fitsLocal(def, x, y, rot, ignore)
	local w, h = Items.Footprint(def, rot)
	if x < 1 or y < 1 or x + w - 1 > GW or y + h - 1 > GH then
		return false
	end
	for i = x, x + w - 1 do
		for j = y, y + h - 1 do
			local e = entryAt(i, j)
			if e and e ~= ignore then
				return false
			end
		end
	end
	return true
end
local toastToken = 0
local function toast(text)
	toastToken += 1
	local token = toastToken
	toastLabel.Text = text
	toastLabel.TextTransparency = 0
	task.delay(2.4, function()
		if token == toastToken then
			FX.Tween(toastLabel, 0.5, { TextTransparency = 1 })
		end
	end)
end

local function drawTile(entry)
	local def = Items.Get(entry.Value)
	if not def then
		return
	end
	local tile = tiles[entry]
	if not tile then
		tile = make("ImageButton", grid, { Name = entry.Name, Image = "", AutoButtonColor = false, BackgroundColor3 = CARD, BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 3 })
		make("UIStroke", tile, { Name = "Line", Color = WHITE, Transparency = 0.5, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		make("ImageLabel", tile, { Name = "Icon", Image = iconFor(def), BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 })
		local tag = make("TextLabel", tile, { Name = "Tag", Text = def.Name, BackgroundTransparency = 1, Position = UDim2.new(0, 6, 1, -22), Size = UDim2.new(1, -12, 0, 20), FontFace = FONT, TextSize = 14, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 })
		tag.TextStrokeTransparency = 0.4
		tile.MouseEnter:Connect(function()
			if not carrying then
				cx, cy = entry:GetAttribute("X"), entry:GetAttribute("Y")
				refreshCursor()
			end
		end)
		tile.Activated:Connect(function()
			if not carrying then
				cx, cy = entry:GetAttribute("X"), entry:GetAttribute("Y")
				pickUp()
			end
		end)
		tiles[entry] = tile
	end
	local rot = entry:GetAttribute("Rot") or 0
	local w, h = Items.Footprint(def, rot)
	local x, y = entry:GetAttribute("X") or 1, entry:GetAttribute("Y") or 1
	tile.Position = UDim2.fromOffset((x - 1) * CELL + 3, (y - 1) * CELL + 3)
	tile.Size = UDim2.fromOffset(w * CELL - 6, h * CELL - 6)
	local icon = tile.Icon
	if rot == 1 then
		icon.Size = UDim2.fromOffset(h * CELL - 18, w * CELL - 18)
		icon.Rotation = 90
	else
		icon.Size = UDim2.fromOffset(w * CELL - 18, h * CELL - 18)
		icon.Rotation = 0
	end
	tile.Visible = not (carrying and carrying.entry == entry)
end

function refreshCursor()
	local w, h = 1, 1
	if carrying then
		w, h = Items.Footprint(carrying.def, carrying.rot)
		cx = math.clamp(cx, 1, GW - w + 1)
		cy = math.clamp(cy, 1, GH - h + 1)
		local ok = fitsLocal(carrying.def, cx, cy, carrying.rot, carrying.entry)
		ghost.Visible = true
		ghost.Position = UDim2.fromOffset((cx - 1) * CELL, (cy - 1) * CELL)
		ghost.Size = UDim2.fromOffset(w * CELL, h * CELL)
		ghost.BackgroundColor3 = ok and Color3.fromRGB(90, 160, 90) or Color3.fromRGB(170, 60, 60)
	else
		ghost.Visible = false
		local e = entryAt(cx, cy)
		if e then
			local def = Items.Get(e.Value)
			w, h = Items.Footprint(def, e:GetAttribute("Rot") or 0)
			cx, cy = e:GetAttribute("X"), e:GetAttribute("Y")
		end
	end
	cursor.Position = UDim2.fromOffset((cx - 1) * CELL, (cy - 1) * CELL)
	cursor.Size = UDim2.fromOffset(w * CELL, h * CELL)
	local focus = carrying and carrying.entry or entryAt(cx, cy)
	local def = focus and Items.Get(focus.Value)
	itemName.Text = def and def.Name or ""
	itemSize.Text = def and string.format("%d x %d", def.W, def.H) or ""
	itemDesc.Text = def and def.Description or "Empty space."
	movePrompt.Label.Text = carrying and "Place" or "Move"
	usePrompt.Visible = def ~= nil and def.Use ~= nil and not carrying
	dropPrompt.Visible = focus ~= nil and not carrying
	rotatePrompt.Visible = carrying ~= nil
	local used = 0
	for _, e in inventory:GetChildren() do
		local d = Items.Get(e.Value)
		if d then
			used += d.W * d.H
		end
	end
	capacity.Text = string.format("Space used  %d / %d", used, GW * GH)
end

local function redraw()
	for entry, tile in tiles do
		if entry.Parent ~= inventory then
			tile:Destroy()
			tiles[entry] = nil
		end
	end
	for _, entry in inventory:GetChildren() do
		drawTile(entry)
	end
	refreshCursor()
end

function pickUp()
	if busy then
		return
	end
	if carrying then
		local c = carrying
		if not fitsLocal(c.def, cx, cy, c.rot, c.entry) then
			toast("It doesn't fit there.")
			return
		end
		busy = true
		local ok, msg = action:InvokeServer("Move", c.entry.Name, cx, cy, c.rot)
		busy = false
		if not ok and msg then
			toast(msg)
		end
		if ok or not c.entry.Parent then
			carrying = nil
		end
		redraw()
		return
	end
	local e = entryAt(cx, cy)
	if e then
		carrying = { entry = e, def = Items.Get(e.Value), rot = e:GetAttribute("Rot") or 0 }
		redraw()
	end
end
local function rotate()
	if carrying then
		carrying.rot = 1 - carrying.rot
		refreshCursor()
	end
end
local function cancel()
	if carrying then
		carrying = nil
		redraw()
		return true
	end
	return false
end
local function request(kind)
	if busy or carrying then
		return
	end
	local e = entryAt(cx, cy)
	if not e then
		return
	end
	busy = true
	local ok, msg = action:InvokeServer(kind, e.Name)
	busy = false
	if msg then
		toast(msg)
	elseif ok and kind == "Drop" then
		toast("Dropped " .. Items.Get(e.Value).Name .. ".")
	end
	redraw()
end
local function move(dx, dy)
	if carrying then
		cx += dx
		cy += dy
	else
		local startX, startY = cx, cy
		local e = entryAt(cx, cy)
		local w, h = 1, 1
		if e then
			w, h = Items.Footprint(Items.Get(e.Value), e:GetAttribute("Rot") or 0)
		end
		cx = math.clamp(cx + (dx > 0 and w or dx), 1, GW)
		cy = math.clamp(cy + (dy > 0 and h or dy), 1, GH)
		if cx == startX and cy == startY then
			return
		end
	end
	refreshCursor()
end

local function playable()
	return player:GetAttribute("GameStarted") == true and player:GetAttribute("RoundStatus") == "Playing" and not player:GetAttribute("SettingsOpen") and not player:GetAttribute("MenuTransition")
end
local function setOpen(value)
	if value and not playable() then
		return
	end
	if open == value then
		return
	end
	open = value
	carrying = nil
	local promptService = game:GetService("ProximityPromptService")
	if value then
		savedPrompts = promptService.Enabled
		promptService.Enabled = false
		gui.Enabled = true
		root.GroupTransparency = 1
		root.Position = UDim2.new(0.5, 0, 0.5, 14)
		FX.Tween(root, 0.25, { GroupTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) })
		if controls then
			controls:Disable()
		end
		CAS:BindActionAtPriority("SurvivalCaseInput", function(_, state, input)
			if state ~= Enum.UserInputState.Begin then
				return Enum.ContextActionResult.Sink
			end
			local k = input.KeyCode
			if k == Enum.KeyCode.Left or k == Enum.KeyCode.A or k == Enum.KeyCode.DPadLeft then
				move(-1, 0)
			elseif k == Enum.KeyCode.Right or k == Enum.KeyCode.D or k == Enum.KeyCode.DPadRight then
				move(1, 0)
			elseif k == Enum.KeyCode.Up or k == Enum.KeyCode.W or k == Enum.KeyCode.DPadUp then
				move(0, -1)
			elseif k == Enum.KeyCode.Down or k == Enum.KeyCode.S or k == Enum.KeyCode.DPadDown then
				move(0, 1)
			elseif k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonA then
				task.spawn(pickUp)
			elseif k == Enum.KeyCode.R or k == Enum.KeyCode.ButtonY then
				rotate()
			elseif k == Enum.KeyCode.F or k == Enum.KeyCode.ButtonX then
				task.spawn(request, "Use")
			elseif k == Enum.KeyCode.Q then
				task.spawn(request, "Drop")
			elseif k == Enum.KeyCode.Backspace or k == Enum.KeyCode.ButtonB then
				if not cancel() then
					setOpen(false)
				end
			end
			return Enum.ContextActionResult.Sink
		end, false, 9000, Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.A, Enum.KeyCode.D, Enum.KeyCode.W, Enum.KeyCode.S, Enum.KeyCode.E, Enum.KeyCode.R, Enum.KeyCode.F, Enum.KeyCode.Q, Enum.KeyCode.Backspace, Enum.KeyCode.Space, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight, Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY)
		redraw()
	else
		CAS:UnbindAction("SurvivalCaseInput")
		if savedPrompts and player:GetAttribute("GameStarted") == true then
			promptService.Enabled = true
		end
		if controls and player:GetAttribute("GameStarted") == true then
			controls:Enable()
		end
		local t = FX.Tween(root, 0.18, { GroupTransparency = 1 })
		task.spawn(function()
			t.Completed:Wait()
			if not open then
				gui.Enabled = false
			end
		end)
	end
end

toggle.Event:Connect(function()
	setOpen(not open)
end)
closePrompt.Activated:Connect(function()
	setOpen(false)
end)
movePrompt.Activated:Connect(function()
	task.spawn(pickUp)
end)
rotatePrompt.Activated:Connect(rotate)
usePrompt.Activated:Connect(function()
	task.spawn(request, "Use")
end)
dropPrompt.Activated:Connect(function()
	task.spawn(request, "Drop")
end)
UIS.InputBegan:Connect(function(input, processed)
	if not open then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		cancel()
	elseif (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and carrying and not processed then
		local pos = Vector2.new(input.Position.X, input.Position.Y)
		local topLeft, size = grid.AbsolutePosition, grid.AbsoluteSize
		if pos.X >= topLeft.X and pos.Y >= topLeft.Y and pos.X <= topLeft.X + size.X and pos.Y <= topLeft.Y + size.Y then
			local rel = (pos - topLeft) / (CELL * scale.Scale)
			local w, h = Items.Footprint(carrying.def, carrying.rot)
			cx = math.floor(rel.X - w / 2 + 0.5) + 1
			cy = math.floor(rel.Y - h / 2 + 0.5) + 1
			refreshCursor()
		end
		task.spawn(pickUp)
	end
end)
grid.InputChanged:Connect(function(input)
	if open and carrying and input.UserInputType == Enum.UserInputType.MouseMovement then
		local rel = (Vector2.new(input.Position.X, input.Position.Y) - grid.AbsolutePosition) / (CELL * scale.Scale)
		local w, h = Items.Footprint(carrying.def, carrying.rot)
		cx = math.floor(rel.X - w / 2 + 0.5) + 1
		cy = math.floor(rel.Y - h / 2 + 0.5) + 1
		refreshCursor()
	end
end)
inventory.ChildAdded:Connect(function()
	if open then
		redraw()
	end
end)
inventory.ChildRemoved:Connect(function()
	if open then
		redraw()
	end
end)
notice.OnClientEvent:Connect(function(text)
	if open then
		toast(text)
	else
		local hud = playerGui:FindFirstChild("SurvivalHUD")
		local pickupNotice = hud and hud:FindFirstChild("PickupNotice")
		if pickupNotice then
			pickupNotice.Text = text
			pickupNotice.TextTransparency = 0
			task.delay(2.6, function()
				if pickupNotice.Text == text then
					FX.Tween(pickupNotice, 0.5, { TextTransparency = 1 })
				end
			end)
		end
	end
end)
for _, name in { "GameStarted", "RoundStatus", "SettingsOpen", "MenuTransition" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		if open and not playable() then
			setOpen(false)
		end
	end)
end
RunService:BindToRenderStep("SurvivalCaseCursor", Enum.RenderPriority.Last.Value + 25, function()
	if open then
		UIS.MouseBehavior = Enum.MouseBehavior.Default
		UIS.MouseIconEnabled = true
	end
end)
task.spawn(function()
	while true do
		if gui.Enabled then
			grain.Position = UDim2.fromOffset(-math.random(0, 1024), -math.random(0, 576))
		end
		task.wait(0.09)
	end
end)
local function resize()
	local size = gui.AbsoluteSize
	scale.Scale = math.clamp(math.min((size.X - 24) / 940, (size.Y - 24) / 520), 0.35, 1.3)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
task.spawn(function()
	local module = player.PlayerScripts:WaitForChild("PlayerModule", 10)
	if module then
		controls = require(module):GetControls()
	end
end)
Words.bindAll(root)
