-- First person, Doors style.
--
-- Two separate jobs:
--   hiding  - head, neck and arms stay hidden whenever the camera is at the
--             player's eye, no matter who is driving the camera. Settings and
--             cutscenes take the camera over as Scriptable, and the head must
--             stay hidden through those too, or you end up looking at the
--             inside of your own face.
--   driving - the eye is nudged forward of the face, and that only happens
--             while the default camera is in charge.
--
-- The eye must stay IN FRONT of the head. Putting it behind puts the camera
-- inside the torso, which is visible, and the screen fills with the inside of
-- your own chest. Arms come from the viewmodel, not from moving the camera.
--
-- This runs straight after the default camera (Camera + 1) so everything that
-- reads the camera later in the frame (arms, torch, gaze) sees the real eye.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local EYE_FORWARD = 0.75   -- studs in front of the head's centre. Keep positive.
local EYE_UP = 0.00
local NEAR_ACC = 2.2       -- accessories this close to the eye are hidden
local MAX_HEAD = 6         -- beyond this we are not in first person
local EASE_OUT = 10        -- how fast the eye slides back out after a wall

local HIDE_ACC = {
	[Enum.AccessoryType.Hat]=true, [Enum.AccessoryType.Hair]=true, [Enum.AccessoryType.Face]=true,
	[Enum.AccessoryType.Eyebrow]=true, [Enum.AccessoryType.Eyelash]=true, [Enum.AccessoryType.Neck]=true,
	[Enum.AccessoryType.Shoulder]=true, [Enum.AccessoryType.Front]=true, [Enum.AccessoryType.Back]=true,
}

-- the real character's head and arms are hidden; the torso and legs show
local SKIP = {
	Head=true, HumanoidRootPart=true,
	LeftUpperArm=true, LeftLowerArm=true, LeftHand=true,
	RightUpperArm=true, RightLowerArm=true, RightHand=true,
	["Left Arm"]=true, ["Right Arm"]=true,
}

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local body, arms, accs = {}, {}, {}
local cachedChar, dirty = nil, true
local charConnections = {}

local function rebuild(char)
	table.clear(body) table.clear(arms) table.clear(accs)
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") then
			local acc = d.Parent and d.Parent:IsA("Accessory") and d.Parent or nil
			if acc then
				local n = string.lower(acc.Name)
				local always = HIDE_ACC[acc.AccessoryType]
					or string.find(n,"hair") or string.find(n,"hat") or string.find(n,"hood")
					or string.find(n,"wing") or string.find(n,"horn") or string.find(n,"mask")
				table.insert(accs, { part = d, always = always and true or false })
			elseif SKIP[d.Name] then
				table.insert(arms, d)
			else
				table.insert(body, d)
			end
		end
	end
	dirty = false
end

local function watch(char)
	for _, c in ipairs(charConnections) do c:Disconnect() end
	table.clear(charConnections)
	cachedChar = char
	dirty = true
	table.insert(charConnections, char.DescendantAdded:Connect(function() dirty = true end))
	table.insert(charConnections, char.DescendantRemoving:Connect(function() dirty = true end))
end

if player.Character then watch(player.Character) end
player.CharacterAdded:Connect(watch)

local function setClear(part, v)
	if part.LocalTransparencyModifier ~= v then part.LocalTransparencyModifier = v end
end

local wasHidden = false
local currentFwd = nil

RunService:BindToRenderStep("FirstPersonBody", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local head = char:FindFirstChild("Head")
	if not hum or not head then return end

	if char ~= cachedChar then watch(char) end
	if dirty then rebuild(char) end

	local camCF = camera.CFrame
	local eyePos = camCF.Position

	local hide = player:GetAttribute("GameStarted") == true
		and (eyePos - head.Position).Magnitude < MAX_HEAD

	if hide then
		for _, p in ipairs(arms) do setClear(p, 1) end
		for _, p in ipairs(body) do if p.Transparency < 1 then setClear(p, 0) end end
		for _, a in ipairs(accs) do
			setClear(a.part, (a.always or (eyePos - a.part.Position).Magnitude < NEAR_ACC) and 1 or 0)
		end
		wasHidden = true
	elseif wasHidden then
		for _, p in ipairs(arms) do setClear(p, 0) end
		for _, p in ipairs(body) do setClear(p, 0) end
		for _, a in ipairs(accs) do setClear(a.part, 0) end
		wasHidden = false
	end

	if not hide or camera.CameraType ~= Enum.CameraType.Custom then
		currentFwd = nil
		return
	end

	if hum.CameraOffset ~= Vector3.zero then hum.CameraOffset = Vector3.zero end

	local facing = camCF.LookVector
	facing = Vector3.new(facing.X, 0, facing.Z)
	facing = facing.Magnitude > 0.001 and facing.Unit or Vector3.new(0,0,-1)

	local fwd = tonumber(player:GetAttribute("FPEyeForward")) or EYE_FORWARD
	if fwd < 0 then fwd = 0 end   -- never let the eye go behind the head
	local up = tonumber(player:GetAttribute("FPEyeUp")) or EYE_UP

	local pivot = eyePos + Vector3.new(0, up, 0)

	local room = fwd
	rayParams.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(pivot, facing * (fwd + 0.35), rayParams)
	if hit then
		room = math.clamp((hit.Position - pivot).Magnitude - 0.35, 0, fwd)
	end

	-- pull in instantly so we never clip into a wall, ease back out so leaving
	-- a wall doesn't pop the view forward
	if currentFwd == nil or room < currentFwd then
		currentFwd = room
	else
		currentFwd += (room - currentFwd) * (1 - math.exp(-EASE_OUT * dt))
	end

	camera.CFrame = CFrame.new(pivot + facing * currentFwd) * camCF.Rotation
end)
