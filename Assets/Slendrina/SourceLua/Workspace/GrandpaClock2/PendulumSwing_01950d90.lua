local RunService = game:GetService("RunService")

local clock = script.Parent
local pendulum = clock:FindFirstChild("Pendulum")
local hours = clock:FindFirstChild("Hours")
local minutes = clock:FindFirstChild("Minutes")
local seconds = clock:FindFirstChild("Seconds")
local bulb = clock:FindFirstChild("lightbulb")
local faceAxis = Vector3.new(1, 0, 0)

local gearParts = {}
for _, name in ipairs({"Gear1", "Gear2", "Gear3", "Gear4"}) do
	local gear = clock:FindFirstChild(name)
	if gear and gear:IsA("BasePart") then
		table.insert(gearParts, gear)
	end
end

local handParts = {}
for _, part in ipairs({hours, minutes, seconds}) do
	if part and part:IsA("BasePart") then
		table.insert(handParts, part)
	end
end

local handPivot
if #handParts > 0 then
	local pivotSum = Vector3.zero
	for _, part in ipairs(handParts) do
		pivotSum += (part.CFrame * CFrame.new(0, 0, part.Size.Z / 2)).Position
	end
	handPivot = pivotSum / #handParts
end

local handStates = {}
if hours and hours:IsA("BasePart") then
	table.insert(handStates, {
		part = hours,
		base = hours.CFrame,
		angle = 0,
		step = -math.rad(1 / 120)
	})
end
if minutes and minutes:IsA("BasePart") then
	table.insert(handStates, {
		part = minutes,
		base = minutes.CFrame,
		angle = 0,
		step = -math.rad(0.1)
	})
end
if seconds and seconds:IsA("BasePart") then
	table.insert(handStates, {
		part = seconds,
		base = seconds.CFrame,
		angle = 0,
		step = -math.rad(6)
	})
end

local gearSpeeds = {7, -9, 9, -7}
local gearStates = {}
for index, gear in ipairs(gearParts) do
	table.insert(gearStates, {
		part = gear,
		base = gear.CFrame,
		angle = 0,
		speed = math.rad(gearSpeeds[index] or 7)
	})
end

local chimeStates = {}
for _, child in ipairs(clock:GetChildren()) do
	if child.Name == "Chime" and child:IsA("BasePart") then
		table.insert(chimeStates, {
			part = child,
			pivot = child.CFrame * CFrame.new(0, child.Size.Y / 2, 0),
			offset = CFrame.new(0, -child.Size.Y / 2, 0)
		})
	end
end

local pointLight
local ringSound
if bulb and bulb:IsA("BasePart") then
	pointLight = bulb:FindFirstChildOfClass("PointLight")
	if not pointLight then
		pointLight = Instance.new("PointLight")
		pointLight.Color = Color3.fromRGB(255, 236, 180)
		pointLight.Range = 10
		pointLight.Brightness = 0
		pointLight.Shadows = true
		pointLight.Parent = bulb
	end

	local emitterAttachment = bulb:FindFirstChild("Flash")
	if emitterAttachment then
		local emitter = emitterAttachment:FindFirstChildOfClass("ParticleEmitter")
		if emitter then
			emitter.Enabled = false
		end
	end

	ringSound = clock:FindFirstChild("MinuteChime")
	if not ringSound then
		ringSound = Instance.new("Sound")
		ringSound.Name = "MinuteChime"
		ringSound.Parent = bulb
	end
	ringSound.SoundId = "rbxassetid://103465399777129"
	ringSound.Volume = 0.2
	ringSound.Looped = false
	ringSound.PlaybackSpeed = 1
	ringSound.RollOffMinDistance = 10
	ringSound.RollOffMaxDistance = 35
end

local pendulumPivot
local pendulumOffset
if pendulum and pendulum:IsA("BasePart") then
	pendulumPivot = pendulum.CFrame * CFrame.new(0, pendulum.Size.Y / 2, 0)
	pendulumOffset = CFrame.new(0, -pendulum.Size.Y / 2, 0)
end

local pendulumMaxAngle = 5
local pendulumSpeed = 2
local pendulumElapsed = 0
local secondAccumulator = 0
local secondsElapsed = 0
local ringElapsed = math.huge
local ringDuration = ringSound and math.max(ringSound.TimeLength, 1.5) or 1.5

local function applyHands()
	if not handPivot then
		return
	end
	for _, state in ipairs(handStates) do
		state.part.CFrame = CFrame.new(handPivot) * CFrame.fromAxisAngle(faceAxis, state.angle) * CFrame.new(-handPivot) * state.base
	end
end

local function applyGears()
	for _, state in ipairs(gearStates) do
		state.part.CFrame = state.base * CFrame.Angles(state.angle, 0, 0)
	end
end

local function resetRingEffect()
	if bulb then
		bulb.Color = Color3.new(1, 1, 1)
		bulb.Transparency = 0
	end
	if pointLight then
		pointLight.Brightness = 0
	end
	for _, state in ipairs(chimeStates) do
		state.part.CFrame = state.pivot * state.offset
	end
end

local function startRing()
	if not ringSound then
		return
	end
	ringElapsed = 0
	ringSound:Stop()
	ringSound.TimePosition = 0
	ringSound:Play()
end

applyHands()
applyGears()
resetRingEffect()

RunService.Heartbeat:Connect(function(deltaTime)
	if pendulum and pendulumPivot and pendulumOffset then
		pendulumElapsed += deltaTime
		local pendulumAngle = math.sin(pendulumElapsed * pendulumSpeed) * math.rad(pendulumMaxAngle)
		pendulum.CFrame = pendulumPivot * CFrame.Angles(pendulumAngle, 0, 0) * pendulumOffset
	end

	for _, state in ipairs(gearStates) do
		state.angle += state.speed * deltaTime
	end
	applyGears()

	secondAccumulator += deltaTime
	while secondAccumulator >= 1 do
		secondAccumulator -= 1
		secondsElapsed += 1
		for _, state in ipairs(handStates) do
			state.angle += state.step
		end
		applyHands()
		if secondsElapsed % 60 == 0 then
			startRing()
		end
	end

	if ringElapsed < ringDuration and bulb and pointLight then
		ringElapsed += deltaTime
		local progress = math.min(ringElapsed / ringDuration, 1)
		local fade = 1 - progress
		local pulse = 0.45 + math.abs(math.sin(ringElapsed * 16)) * 0.55
		bulb.Color = Color3.fromRGB(255, 236, 180)
		bulb.Transparency = 0.2 - 0.15 * pulse * fade
		pointLight.Brightness = 3 * pulse * fade
		for index, state in ipairs(chimeStates) do
			local wobble = math.rad(2.5) * fade * math.sin(ringElapsed * 18 + index * 0.5)
			state.part.CFrame = state.pivot * CFrame.Angles(0, 0, wobble) * state.offset
		end
	else
		resetRingEffect()
	end
end)
