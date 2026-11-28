local Resistance = {}

-- Resistance as a fraction of the original grip. 1.0 is the old, brutal
-- setting; 0.02 means she is barely holding on at all. Raise Difficulty if
-- she becomes too easy to shake off.
Resistance.BaseDistance = 36
Resistance.Difficulty = 0.04
Resistance.RequiredDistance = Resistance.BaseDistance * Resistance.Difficulty
-- The most a single frame may contribute, so one huge flick is not a free win.
Resistance.MaxPerFrame = 900
-- How far off horizontal a pull may be and still count. Higher is more
-- forgiving; this used to demand a pull within about 10 degrees of flat, which
-- is why struggling felt impossible.
Resistance.Tolerance = 1.6

function Resistance.New()
	return { offset = Vector2.zero, drag = 0, direction = 0, idle = 0, breaking = nil, breakFrom = 0, pending = 0, rejected = false }
end

function Resistance.AddInput(state, input)
	local x, y = input.X, input.Y
	if x ~= x or y ~= y or math.abs(x) == math.huge or math.abs(y) == math.huge then return end
	if math.abs(x) < 0.08 then return end
	-- a pull counts as long as it is more sideways than not
	if math.abs(y) > math.abs(x) * Resistance.Tolerance + 0.5 then return end
	state.pending += x
end

function Resistance.Step(state, input, dt)
	dt = math.clamp(dt, 0.0001, 0.1)
	if input then Resistance.AddInput(state, input) end

	local x = state.pending
	state.pending = 0

	if state.breaking then
		state.breaking += dt
		local t = math.clamp(state.breaking / 0.28, 0, 1)
		local a = t * t * (3 - 2 * t)
		state.offset = Vector2.new(state.breakFrom + (-state.direction * math.rad(65) - state.breakFrom) * a, 0)
		return state.offset, t >= 1
	end

	if x ~= 0 then
		-- shaking back and forth now builds progress just as well as one long
		-- pull; changing direction no longer throws the struggle away
		state.direction = x > 0 and 1 or -1
		state.idle = 0
		state.drag += math.min(math.abs(x), Resistance.MaxPerFrame * dt)
	else
		state.idle += dt
		if state.idle > 0.6 then state.drag *= math.exp(-1.2 * dt) end
	end

	local target = -state.direction * math.rad(20) * math.clamp(state.drag / Resistance.RequiredDistance, 0, 1)
	state.offset = Vector2.new(state.offset.X + (target - state.offset.X) * (1 - math.exp(-18 * dt)), 0)

	if state.drag >= Resistance.RequiredDistance then
		state.breaking = 0
		state.breakFrom = state.offset.X
	end

	return state.offset, false
end

return Resistance
