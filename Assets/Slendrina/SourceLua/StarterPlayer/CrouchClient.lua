local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local FX = require(ReplicatedStorage:WaitForChild("SurvivalUI"):WaitForChild("Presentation"))
local menuRoot = ReplicatedStorage:WaitForChild("SlendrinaMenu")
local Config = require(menuRoot:WaitForChild("Config"))
local WHITE, RED = Config.White, Config.Red
local CROUCH_DROP = 1.9
local CROUCH_SPEED = 0.5

local function make(class, parent, props)
	local item = Instance.new(class)
	for k, v in props do
		item[k] = v
	end
	item.Parent = parent
	return item
end

local baseScale = 1
local Native = require(ReplicatedStorage:WaitForChild("SurvivalUI"):WaitForChild("NativeUI"))
local gui = make("ScreenGui", playerGui, { Name = "CrouchHUD", ResetOnSpawn = false, DisplayOrder = 21, Enabled = false, IgnoreGuiInset = false })
local holder = make("Frame", gui, { Name = "Crouch", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 18, 0.5, 0), Size = UDim2.fromOffset(78, 78), BackgroundTransparency = 1 })
local scale = make("UIScale", holder, { Scale = 1 })
local art = Native.Icon(holder, "Art", "Bag", 0, 0, 78, 78, false)
local cover = make("Frame", holder, { Name = "Cover", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = Color3.fromRGB(10, 10, 12), BorderSizePixel = 0, ZIndex = 4 })
make("UICorner", cover, { CornerRadius = UDim.new(1, 0) })
local button = make("TextButton", holder, { Name = "CrouchButton", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6 })
local tint = make("Frame", holder, { Name = "Active", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(62, 62), BackgroundColor3 = RED, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 })
make("UICorner", tint, { CornerRadius = UDim.new(1, 0) })
local glyph = make("Frame", holder, { Name = "Glyph", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, ZIndex = 5 })
make("UIScale", glyph, { Scale = 0.78 })
local parts = {}
local function block(name, w, h)
	local f = make("Frame", glyph, { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.fromRGB(10, 10, 12), BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 5 })
	make("UIStroke", f, { Color = WHITE, Thickness = 1.4, Transparency = 0.05 })
	local ghost = make("Frame", f, { Name = "Sketch", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0.7, 0.5, -0.6), Size = UDim2.new(1, 0.6, 1, -0.4), Rotation = 3, BackgroundTransparency = 1, ZIndex = 5 })
	make("UIStroke", ghost, { Color = WHITE, Thickness = 0.8, Transparency = 0.55 })
	parts[name] = f
	return f
end
local poses = {
	Stand = {
		Head = { 15, 4, 7, 7, 0 },
		Torso = { 15, 12.5, 9, 9, 0 },
		ArmL = { 9, 12.5, 3, 9, 0 },
		ArmR = { 21, 12.5, 3, 9, 0 },
		LegL = { 12.8, 22.5, 4, 9, 0 },
		LegR = { 17.2, 22.5, 4, 9, 0 },
	},
	Crouch = {
		Head = { 15, 10.5, 7, 7, 0 },
		Torso = { 15, 18, 9, 7, 0 },
		ArmL = { 9.3, 18.8, 3, 7, 18 },
		ArmR = { 20.7, 18.8, 3, 7, -18 },
		LegL = { 11.6, 25, 4, 6, 28 },
		LegR = { 18.4, 25, 4, 6, -28 },
	},
}
for name, p in poses.Stand do
	block(name, p[3], p[4])
end
local function pose(which, t)
	for name, p in poses[which] do
		local f = parts[name]
		if t == 0 then
			f.Position = UDim2.fromOffset(p[1], p[2])
			f.Size = UDim2.fromOffset(p[3], p[4])
			f.Rotation = p[5]
		else
			FX.Tween(f, t, { Position = UDim2.fromOffset(p[1], p[2]), Size = UDim2.fromOffset(p[3], p[4]), Rotation = p[5] })
		end
	end
end
pose("Stand", 0)
local key = make("TextLabel", holder, { Name = "Key", Text = "C", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(40, 18), BackgroundTransparency = 1, Font = Enum.Font.Antique, TextSize = 16, TextColor3 = WHITE, TextStrokeTransparency = 0.35 })
local hover = make("UIScale", button, { Scale = 1 })
button.MouseEnter:Connect(function()
	FX.Tween(scale, 0.28, { Scale = baseScale * 1.045 })
end)
button.MouseLeave:Connect(function()
	FX.Tween(scale, 0.38, { Scale = baseScale })
end)

local function hudScale(vp)
	if not vp then
		return 1
	end
	if UIS.TouchEnabled and not UIS.KeyboardEnabled then
		return math.clamp(math.min(vp.X / 1600, vp.Y / 900), 0.4, 0.8)
	end
	return math.clamp(math.min(vp.X / 1280, vp.Y / 760), 0.52, 1.15)
end
local crouched = false
local offset = 0
local savedSpeed

local function humanoid()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end
local function allowed()
	local hum = humanoid()
	return hum ~= nil and hum.Health > 0 and not hum.SeatPart and player:GetAttribute("GameStarted") == true and not player:GetAttribute("GamePaused") and not player:GetAttribute("SettingsOpen") and not player:GetAttribute("MenuTransition") and not player:GetAttribute("SlendrinaLocked") and not player:GetAttribute("SlendrinaDying") and not player:GetAttribute("ChairTransition")
end
local function drawGlyph()
	pose(crouched and "Crouch" or "Stand", 0.22)
	FX.Tween(tint, 0.2, { BackgroundTransparency = crouched and 0.3 or 1 })
end
local function setCrouch(value)
	if value and not allowed() then
		return
	end
	if crouched == value then
		return
	end
	crouched = value
	player:SetAttribute("Crouching", value)
	local hum = humanoid()
	if hum then
		if value then
			savedSpeed = hum.WalkSpeed > 0 and hum.WalkSpeed or game.StarterPlayer.CharacterWalkSpeed
			hum.WalkSpeed = savedSpeed * CROUCH_SPEED
		elseif savedSpeed and math.abs(hum.WalkSpeed - savedSpeed * CROUCH_SPEED) < 0.01 then
			hum.WalkSpeed = savedSpeed
		end
	end
	drawGlyph()
end

button.Activated:Connect(function()
	setCrouch(not crouched)
end)
local CAS = game:GetService("ContextActionService")
local lastToggle = 0
local function toggleCrouch()
	if UIS:GetFocusedTextBox() then
		return
	end
	if os.clock() - lastToggle < 0.15 then
		return
	end
	lastToggle = os.clock()
	setCrouch(not crouched)
end
CAS:BindActionAtPriority("SlendrinaCrouch", function(_, state)
	if state == Enum.UserInputState.Begin then
		toggleCrouch()
	end
	return Enum.ContextActionResult.Sink
end, false, 3600, Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonR3, Enum.KeyCode.ButtonB)
UIS.InputBegan:Connect(function(input, processed)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	if input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.LeftControl then
		toggleCrouch()
	end
end)
player.CharacterAdded:Connect(function()
	crouched = false
	offset = 0
	savedSpeed = nil
	player:SetAttribute("Crouching", false)
	drawGlyph()
end)

RunService.RenderStepped:Connect(function(dt)
	local started = player:GetAttribute("GameStarted") == true and not player:GetAttribute("SettingsOpen") and not player:GetAttribute("MenuTransition")
	gui.Enabled = started
	key.Visible = UIS.KeyboardEnabled
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
	local want = hudScale(vp)
	if math.abs(want - baseScale) > 0.001 then
		baseScale = want
		scale.Scale = want
	end
	if crouched and not allowed() then
		setCrouch(false)
	end
	local hum = humanoid()
	if hum then
		local goal = crouched and -CROUCH_DROP or 0
		offset += (goal - offset) * (1 - math.exp(-dt * 10))
		if math.abs(goal - offset) < 0.001 then
			offset = goal
		end
		local current = hum.CameraOffset
		hum.CameraOffset = Vector3.new(current.X, offset, current.Z)
	end
end)
drawGlyph()
