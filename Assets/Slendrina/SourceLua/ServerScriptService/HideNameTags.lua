local Players=game:GetService("Players")
local function hide(char)
	local hum=char:WaitForChild("Humanoid",10)
	if hum then
		hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
		hum.NameDisplayDistance=0
		hum.HealthDisplayDistance=0
	end
end
local function watch(p)
	p.CharacterAdded:Connect(hide)
	if p.Character then task.spawn(hide,p.Character) end
end
Players.PlayerAdded:Connect(watch)
for _,p in Players:GetPlayers() do watch(p) end
