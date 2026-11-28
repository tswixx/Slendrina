local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local me = Players.LocalPlayer
local hidden = {}
local muted = {} 
local function sameSession(other)
	local mine = me:GetAttribute("SessionId")
	if me:GetAttribute("GameStarted") ~= true then
		return false
	end
	return mine ~= nil and other:GetAttribute("GameStarted") == true and other:GetAttribute("SessionId") == mine
end
local function apply(char, show)
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") then
			if show then
				if hidden[d] ~= nil then
					d.LocalTransparencyModifier = 0
					d.CanCollide = hidden[d]
					d.CanTouch = true
					d.CanQuery = true
					hidden[d] = nil
				end
			else
				if hidden[d] == nil then hidden[d] = d.CanCollide end
				d.LocalTransparencyModifier = 1
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = false
			end
		elseif d:IsA("Decal") then
			d.LocalTransparencyModifier = show and 0 or 1
		elseif d:IsA("Sound") then
			if show then
				if muted[d] then d.Volume = muted[d] muted[d] = nil end
			elseif not muted[d] then
				muted[d] = d.Volume
				d.Volume = 0
			end
		elseif d:IsA("BillboardGui") or d:IsA("SurfaceGui") then
			d.Enabled = show
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
end
-- Hiding other sessions does not need to run every frame. Ten times a second
-- is invisible to the player and a fraction of the work.
local sinceSweep = 0
RunService.Heartbeat:Connect(function(dt)
	sinceSweep += dt
	if sinceSweep < 0.1 then return end
	sinceSweep = 0
	for _, other in Players:GetPlayers() do
		if other ~= me and other.Character then
			apply(other.Character, sameSession(other))
		end
	end
	for part in hidden do
		if not part.Parent then hidden[part] = nil end
	end
	for sound in muted do
		if not sound.Parent then muted[sound] = nil end
	end
end)
