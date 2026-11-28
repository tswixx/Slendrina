local Players=game:GetService("Players")
local package=game:GetService("ReplicatedStorage"):WaitForChild("SlendrinaEncounter")
local remote=package:WaitForChild("MenuEvent")
local choices={Easy=4,Medium=3,Hard=2}
local saved,paused,returning,lastRequest={},{},{},{}
local function resetController(name,player)
 local reset=package:FindFirstChild(name)
 if reset and reset:IsA("BindableFunction") then reset:Invoke(player) end
end
local function restorePaused(player)
 local old=paused[player]
 paused[player]=nil
 if old and old.root.Parent==player.Character and old.humanoid.Parent then
  old.root.Anchored=old.anchored
  old.humanoid.WalkSpeed=old.speed
  old.humanoid.AutoRotate=old.rotate
 end
end
local function freeze(player,character)
 local h=character:WaitForChild("Humanoid")
 local r=character:WaitForChild("HumanoidRootPart")
 if player.Character~=character or player:GetAttribute("GameStarted")==true then return end
 if not saved[player] or saved[player].root~=r then saved[player]={root=r,anchored=r.Anchored,speed=h.WalkSpeed,rotate=h.AutoRotate} end
 r.Anchored=true h.WalkSpeed=0 h.AutoRotate=false
end
local function setup(player)
 player:SetAttribute("GameStarted",false)
 player:SetAttribute("MenuActive",true)
 player:SetAttribute("GamePaused",false)
 player:SetAttribute("GameDifficulty","Medium")
 player:SetAttribute("EncounterStareSeconds",3)
 player.CharacterAdded:Connect(function(c)
  paused[player]=nil
  player:SetAttribute("GamePaused",false)
  task.spawn(freeze,player,c)
 end)
 if player.Character then task.spawn(freeze,player,player.Character) end
end
Players.PlayerAdded:Connect(setup)
for _,p in Players:GetPlayers() do setup(p) end

local function startPlayer(player,difficulty,chapterId)
 if chapterId~=nil and chapterId~="House" then return false end
 if returning[player] or not choices[difficulty] or player:GetAttribute("GameStarted")==true then return false end
 local character=player.Character
 local h=character and character:FindFirstChildOfClass("Humanoid")
 local r=character and character:FindFirstChild("HumanoidRootPart")
 if not h or not r or h.Health<=0 then return false end
 player:SetAttribute("GameChapter","House")
 player:SetAttribute("LastChapter","House")
 player:SetAttribute("GameDifficulty",difficulty)
 player:SetAttribute("EncounterStareSeconds",choices[difficulty])
 local old=saved[player]
 if old and old.root==r then r.Anchored=old.anchored h.WalkSpeed=old.speed h.AutoRotate=old.rotate
 else r.Anchored=false h.WalkSpeed=game.StarterPlayer.CharacterWalkSpeed h.AutoRotate=true end
 saved[player]=nil
 player:SetAttribute("GamePaused",false)
 player:SetAttribute("GameStarted",true)
 player:SetAttribute("MenuActive",false)
 remote:FireClient(player,"Started")
 return true
end
local hooks=game:GetService("ServerStorage"):FindFirstChild("MenuServerHooks") or Instance.new("Folder")
hooks.Name="MenuServerHooks" hooks.Parent=game:GetService("ServerStorage")
local startHook=hooks:FindFirstChild("StartPlayer") or Instance.new("BindableFunction")
startHook.Name="StartPlayer" startHook.Parent=hooks
startHook.OnInvoke=startPlayer

remote.OnServerEvent:Connect(function(player,action,difficulty,chapterId)
 if action=="Return" then
  if returning[player] or player:GetAttribute("GameStarted")~=true then return end
  returning[player]=true
  player:SetAttribute("GameStarted",false)
  player:SetAttribute("MenuActive",true)
  player:SetAttribute("GamePaused",true)
  restorePaused(player)
  resetController("ResetEncounterForMenu",player)
  resetController("ResetChairForMenu",player)
  saved[player]=nil
  remote:FireClient(player,"Returning")
  local ok,err=pcall(function() player:LoadCharacterAsync() end)
  if not player.Parent then returning[player]=nil return end
  player:SetAttribute("GamePaused",false)
  if player.Character then freeze(player,player.Character) end
  returning[player]=nil
  if not ok then warn("Menu character reset failed: "..tostring(err)) end
  remote:FireClient(player,ok and "Returned" or "ReturnFailed")
  return
 end
 if returning[player] then return end
 if action=="Settings" then
  if typeof(difficulty)~="boolean" or player:GetAttribute("GameStarted")~=true then return end
  if difficulty then
   if paused[player] then return end
   player:SetAttribute("GamePaused",true)
   resetController("ResetEncounterForMenu",player)
   resetController("ResetChairForMenu",player)
   local c=player.Character
   local h=c and c:FindFirstChildOfClass("Humanoid")
   local r=c and c:FindFirstChild("HumanoidRootPart")
   if h and r and h.Health>0 then
    paused[player]={root=r,humanoid=h,anchored=r.Anchored,speed=h.WalkSpeed,rotate=h.AutoRotate}
    r.Anchored=true h.WalkSpeed=0 h.AutoRotate=false
   end
  else
   restorePaused(player)
   player:SetAttribute("GamePaused",false)
  end
  return
 end
 if action~="Start" then return end
 if os.clock()-(lastRequest[player] or 0)<0.3 then return end
 lastRequest[player]=os.clock()
 startPlayer(player,difficulty,chapterId)
end)
Players.PlayerRemoving:Connect(function(p) saved[p]=nil paused[p]=nil returning[p]=nil lastRequest[p]=nil end)
