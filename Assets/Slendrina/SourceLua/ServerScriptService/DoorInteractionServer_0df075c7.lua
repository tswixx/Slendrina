-- DoorInteractionServer
-- A door is a Model holding a "base" union (the wall and frame), a "handle"
-- and the panels that make up the leaf.
--
-- The base unions in this house are built rotated, so their local X axis is
-- world up. Everything below therefore works in WORLD space: the hinge is a
-- vertical line, and the wall direction is taken as whichever of the base's
-- axes is horizontal and longest. Nothing is renamed or reparented; the prompt
-- is made at run time and the leaf swings by CFrame.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local OPEN_ANGLE = 85
local OPEN_TIME = 0.55
local CLOSE_TIME = 0.45
local REACH = 9
local SPLIT = 1.5        -- a gap wider than this means a second leaf

local UP = Vector3.new(0, 1, 0)
local doors = {}

-- how far a part reaches along a world axis
local function reach(part, axis)
	local cf = part.CFrame
	return (math.abs(axis:Dot(cf.RightVector)) * part.Size.X
		+ math.abs(axis:Dot(cf.UpVector)) * part.Size.Y
		+ math.abs(axis:Dot(cf.LookVector)) * part.Size.Z) * 0.5
end

local function wallAxis(base)
	local cf = base.CFrame
	local best, bestLen
	for _, c in ipairs({ { cf.RightVector, base.Size.X }, { cf.UpVector, base.Size.Y }, { cf.LookVector, base.Size.Z } }) do
		local flat = Vector3.new(c[1].X, 0, c[1].Z)
		if flat.Magnitude > 0.7 and (not bestLen or c[2] > bestLen) then
			best, bestLen = flat.Unit, c[2]
		end
	end
	return best
end

local function apply(d)
	for _, leaf in ipairs(d.leaves) do
		local turn = CFrame.Angles(0, math.rad(leaf.target * d.t), 0)
		for part, off in pairs(leaf.offsets) do
			if part.Parent then part.CFrame = leaf.hinge * turn * off end
		end
	end
end

local function animate(d, to, dur)
	d.token += 1
	local token = d.token
	local from = d.t
	local start = os.clock()
	task.spawn(function()
		while true do
			if d.token ~= token then return end
			local a = math.clamp((os.clock() - start) / dur, 0, 1)
			d.t = from + (to - from) * (1 - (1 - a) ^ 3)
			apply(d)
			if a >= 1 then break end
			RunService.Heartbeat:Wait()
		end
	end)
end

-- an open leaf stops blocking the doorway, so you can always walk through
local function setSolid(d, solid)
	for _, leaf in ipairs(d.leaves) do
		for part, was in pairs(leaf.solid) do
			if part.Parent then part.CanCollide = solid and was or false end
		end
	end
end

-- A double door is two separate models. When one leaf is worked, its partner
-- has to move with it.
-- Which way a leaf must turn about world up so its free edge moves toward
-- wantDir. This has to be worked out in WORLD space. The two models of a
-- double door are rotated 180 degrees from each other, so a per-model sign
-- sent one leaf outward and the other inward. In world space both leaves
-- swing to the same side and the pair spreads wide open.
local function swingSign(leaf, wantDir)
	local swing = UP:Cross(leaf.armDir)
	return (swing:Dot(wantDir) >= 0) and 1 or -1
end

local function openPartner(p, wantDir, amount)
	if p.open then return end
	for _, leaf in ipairs(p.leaves) do
		leaf.target = amount * swingSign(leaf, wantDir)
	end
	animate(p, 1, tonumber(p.model:GetAttribute("DoorOpenTime")) or OPEN_TIME)
	p.open = true
	setSolid(p, false)
	if p.prompt then p.prompt.ActionText = "Close" end
end

local function closePartner(p)
	if not p.open then return end
	animate(p, 0, tonumber(p.model:GetAttribute("DoorCloseTime")) or CLOSE_TIME)
	p.open = false
	task.delay(CLOSE_TIME, function() if not p.open then setSolid(p, true) end end)
	if p.prompt then p.prompt.ActionText = "Open" end
end

local function build(model)
	if doors[model] then return end

	local handle, base
	for _, c in ipairs(model:GetChildren()) do
		if c:IsA("BasePart") then
			local n = string.lower(c.Name)
			if n == "handle" then handle = c elseif n == "base" then base = c end
		end
	end
	if not handle or not base then return end

	local wall = wallAxis(base)
	if not wall then return end
	local thru = UP:Cross(wall)              -- straight through the doorway
	local origin = base.Position
	local frameHalf = reach(base, wall)

	-- "base" is the door's own slab, not a wall: it is only a little wider than
	-- the panels it carries. The whole door swings as one piece - slab, panels
	-- and handle - so nothing is left hanging in the frame.
	local panels = {}
	for _, c in ipairs(model:GetChildren()) do
		if c:IsA("BasePart") then
			local along = (c.Position - origin):Dot(wall)
			local half = reach(c, wall)
			table.insert(panels, {
				part = c,
				lo = along - half,
				hi = along + half,
				thru = (c.Position - origin):Dot(thru),
				isHandle = (c == handle),
			})
		end
	end
	if #panels == 0 then return end
	table.sort(panels, function(a, b) return a.lo < b.lo end)

	-- one leaf unless there is a real gap between panels
	local groups = {}
	for _, p in ipairs(panels) do
		local g = groups[#groups]
		if g and p.lo <= g.hi + SPLIT then
			g.hi = math.max(g.hi, p.hi)
			g.thru += p.thru
			table.insert(g.parts, p)
		else
			table.insert(groups, { lo = p.lo, hi = p.hi, thru = p.thru, parts = { p } })
		end
	end

	local d = { model = model, t = 0, token = 0, open = false, leaves = {} }
	local hx = (handle.Position - origin):Dot(wall)

	for _, g in ipairs(groups) do
		-- hinge on the edge furthest from the handle, or from the frame edge
		local hingeAlong
		if hx >= g.lo - SPLIT and hx <= g.hi + SPLIT then
			hingeAlong = (math.abs(hx - g.lo) > math.abs(hx - g.hi)) and g.lo or g.hi
		else
			hingeAlong = (math.abs(g.hi - frameHalf) < math.abs(g.lo + frameHalf)) and g.hi or g.lo
		end
		local leafDir = (hingeAlong == g.lo) and 1 or -1

		local pivot = origin + wall * hingeAlong + thru * (g.thru / #g.parts)
		local hinge = CFrame.new(Vector3.new(pivot.X, origin.Y, pivot.Z))

		local leaf = { hinge = hinge, leafDir = leafDir, armDir = wall * leafDir, target = 0, offsets = {}, solid = {} }
		for _, p in ipairs(g.parts) do
			leaf.offsets[p.part] = hinge:ToObjectSpace(p.part.CFrame)
			leaf.solid[p.part] = p.part.CanCollide
		end
		table.insert(d.leaves, leaf)
	end

	-- outline the whole door
	local outline = base

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "DoorPrompt"
	prompt.ActionText = "Open"
	prompt.ObjectText = ""
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = REACH
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("SketchInteraction", true)

	local target = Instance.new("ObjectValue")
	target.Name = "InteractionTarget"
	target.Value = outline
	target.Parent = prompt

	local sound = Instance.new("Sound")
	sound.Name = "DoorSound"
	sound.Volume = 0.6
	sound.RollOffMaxDistance = 40
	sound.Parent = handle

	prompt.Parent = handle
	d.prompt = prompt
	d.sound = sound
	d.handle = handle
	d.origin = origin
	d.wall = wall
	d.thru = thru
	d.outline = outline
	CollectionService:AddTag(model, "InteractionDoor")
	doors[model] = d

	prompt.Triggered:Connect(function(player)
		if player:GetAttribute("GameStarted") ~= true then return end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then return end
		if (root.Position - handle.Position).Magnitude > REACH + 4 then return end

		if d.open then
			animate(d, 0, tonumber(model:GetAttribute("DoorCloseTime")) or CLOSE_TIME)
			if d.partner then closePartner(d.partner) end
			d.open = false
			task.delay(CLOSE_TIME, function() if not d.open then setSolid(d, true) end end)
			prompt.ActionText = "Open"
			local id = model:GetAttribute("DoorCloseSound")
			if id then sound.SoundId = id sound:Play() end
		else
			local forced = tonumber(model:GetAttribute("DoorSwing"))
			local side = (root.Position - origin):Dot(thru)
			local away = forced or ((side >= 0) and -1 or 1)
			local wantDir = thru * away
			local amount = tonumber(model:GetAttribute("DoorOpenAngle")) or OPEN_ANGLE
			for _, leaf in ipairs(d.leaves) do
				leaf.target = amount * swingSign(leaf, wantDir)
			end
			animate(d, 1, tonumber(model:GetAttribute("DoorOpenTime")) or OPEN_TIME)
			if d.partner then openPartner(d.partner, wantDir, amount) end
			d.open = true
			setSolid(d, false)
			prompt.ActionText = "Close"
			local id = model:GetAttribute("DoorOpenSound")
			if id then sound.SoundId = id sound:Play() end
		end
	end)

	return true
end

local built = 0
for _, m in ipairs(workspace:GetDescendants()) do
	if m:IsA("Model") and build(m) then built += 1 end
end

workspace.DescendantAdded:Connect(function(m)
	if m:IsA("Model") then task.defer(build, m) end
end)

-- Pair the leaves of each double door: same wall, side by side, close enough
-- to share one opening.
local all = {}
for _, d in pairs(doors) do table.insert(all, d) end
local pairs_found = 0
for i = 1, #all do
	for j = i + 1, #all do
		local a, b = all[i], all[j]
		if not a.partner and not b.partner then
			local delta = b.origin - a.origin
			local gap = delta.Magnitude
			if gap > 0.1 and gap < 9 and math.abs(a.wall:Dot(b.wall)) > 0.95
				and math.abs(delta.Unit:Dot(a.thru)) < 0.35 then
				a.partner, b.partner = b, a
				pairs_found += 1
				local va = Instance.new("ObjectValue")
				va.Name = "DoorPartner" va.Value = b.outline va.Parent = a.prompt
				local vb = Instance.new("ObjectValue")
				vb.Name = "DoorPartner" vb.Value = a.outline vb.Parent = b.prompt
			end
		end
	end
end

print(("[Doors] %d doors wired up, %d double-door pairs"):format(built, pairs_found))
