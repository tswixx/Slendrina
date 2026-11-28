local Players = game:GetService("Players")
local package = game:GetService("ReplicatedStorage"):WaitForChild("SurvivalUI")

local function apply(character)
	local scale = package:GetAttribute("PlayerScale")
	if typeof(scale) ~= "number" or scale <= 0 then
		scale = 0.95
	end
	local width = package:GetAttribute("PlayerWidth")
	if typeof(width) ~= "number" or width <= 0 then
		width = 0.85
	end

	character:WaitForChild("HumanoidRootPart", 10)
	local humanoid = character:WaitForChild("Humanoid", 10)
	task.wait()
	if not character.Parent then return end

	if math.abs(character:GetScale() - scale) > 0.001 then
		character:ScaleTo(scale)
	end

	-- only ever slim a character once
	if humanoid and character:GetAttribute("Slimmed") ~= true then
		character:SetAttribute("Slimmed", true)
		for _, name in ipairs({ "BodyWidthScale", "BodyDepthScale" }) do
			local value = humanoid:FindFirstChild(name)
			if value and value:IsA("NumberValue") then
				value.Value = value.Value * width
			end
		end
	end
end

local function setup(player)
	player.CharacterAdded:Connect(apply)
	if player.Character then
		task.spawn(apply, player.Character)
	end
end

Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do
	setup(player)
end
