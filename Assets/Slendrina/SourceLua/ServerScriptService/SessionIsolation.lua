-- Gives every player a session: Story Mode players are alone, lobby players share one.
local Players = game:GetService("Players")
local function watch(player)
	player:GetAttributeChangedSignal("GameStarted"):Connect(function()
		if player:GetAttribute("GameStarted") == true then
			if player:GetAttribute("SessionId") == nil then
				player:SetAttribute("SessionId", "solo" .. player.UserId)
			end
		else
			player:SetAttribute("SessionId", nil)
		end
	end)
end
Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do watch(p) end
