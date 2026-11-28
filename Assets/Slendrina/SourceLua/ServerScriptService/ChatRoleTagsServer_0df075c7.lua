local Players = game:GetService("Players")
local GroupService = game:GetService("GroupService")
local GROUP_ID = 14480198
local TESTER_RANK = 253
local DEVELOPERS = {
 [3315968818] = true,
 [2757339650] = true,
 [1797217412] = true,
 [784363824] = true,
 [1228052255] = true,
}
local function assignRole(player)
 if DEVELOPERS[player.UserId] then
  player:SetAttribute("ChatRole", "Developer")
  return
 end
 player:SetAttribute("ChatRole", nil)
 for attempt = 1, 3 do
  local ok, result = pcall(function()
   return GroupService:GetRolesInGroupAsync(player.UserId, GROUP_ID)
  end)
  if player.Parent ~= Players then return end
  if ok then
   if result.IsMember then
    for _, role in ipairs(result.Roles) do
     if role.Rank == TESTER_RANK then
      player:SetAttribute("ChatRole", "Tester")
      return
     end
    end
   end
   return
  end
  if attempt < 3 then task.wait(attempt * 2) else
   warn("[ChatRoleTags] Group lookup failed for " .. player.UserId .. ": " .. tostring(result))
  end
 end
end
Players.PlayerAdded:Connect(assignRole)
for _, player in ipairs(Players:GetPlayers()) do task.spawn(assignRole, player) end
