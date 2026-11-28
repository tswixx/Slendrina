local Targets = {}
function Targets.Get(player)
 local folder=workspace:FindFirstChild("SlendrinaAppearances")
 return folder and folder:FindFirstChild("Slendrina_"..player.UserId)
end
return Targets
