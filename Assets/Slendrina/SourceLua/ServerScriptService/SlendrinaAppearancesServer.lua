local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local ServerStorage=game:GetService("ServerStorage")
local package=game:GetService("ReplicatedStorage"):WaitForChild("SlendrinaEncounter")
local remote=package:WaitForChild("EncounterEvent")
local control=package:WaitForChild("AppearanceControl")
local placement=require(package:WaitForChild("AppearancePlacement"))
local gaze=require(package:WaitForChild("BodyGaze"))
local folder=workspace:FindFirstChild("SlendrinaAppearances") or Instance.new("Folder")
folder.Name="SlendrinaAppearances" folder.Parent=workspace
local template=workspace:FindFirstChild("Slendrina") or ServerStorage:FindFirstChild("SlendrinaTemplate")
if not template then return end
for _,script in template:GetDescendants() do if script:IsA("BaseScript") then script.Enabled=false end end
template.Name="SlendrinaTemplate" template.Parent=ServerStorage
template.Archivable=true
local random=Random.new()
local states={}
local function chairBlocked(player)
 if (player:GetAttribute("GameStarted") ~= true or player:GetAttribute("GamePaused")) then return true end
 local character = player.Character
 local humanoid = character and character:FindFirstChildOfClass("Humanoid")
 return player:GetAttribute("ChairTransition") == true or player:GetAttribute("ChairCameraPhase") == "Moving" or (character and character:GetAttribute("ChairTransition") == true) or (humanoid and (humanoid.Sit or humanoid.SeatPart ~= nil or humanoid:GetState() == Enum.HumanoidStateType.Seated)) or false
end
local function dismiss(player)
 local state=states[player]
 if not state then return end
 state.generation = (state.generation or 0)+1
 if state.model then state.model:Destroy() end
 state.model=nil state.seen=false state.lostAt=nil
 state.nextAt=os.clock()+random:NextNumber(12,24)
 state.traveled=0
end
control.Event:Connect(function(action,player)
 if action=="Dismiss" and not player:GetAttribute("SlendrinaLocked") then dismiss(player) end
end)
local function setup(player)
 states[player]={nextAt=os.clock()+random:NextNumber(6,10),traveled=0,lastView=0,lastPacket=0}
 local function checkChair()
  if chairBlocked(player) and not player:GetAttribute("SlendrinaLocked") then dismiss(player) end
 end
 player:GetAttributeChangedSignal("ChairTransition"):Connect(checkChair)
 player:GetAttributeChangedSignal("ChairCameraPhase"):Connect(checkChair)
 local chairConnections = {}
 local function watchCharacter(character)
  for _,connection in chairConnections do connection:Disconnect() end
  table.clear(chairConnections)
  local humanoid = character:WaitForChild("Humanoid")
  if player.Character ~= character then return end
  table.insert(chairConnections,humanoid.Seated:Connect(checkChair))
  table.insert(chairConnections,humanoid:GetPropertyChangedSignal("Sit"):Connect(checkChair))
  table.insert(chairConnections,humanoid:GetPropertyChangedSignal("SeatPart"):Connect(checkChair))
  table.insert(chairConnections,character:GetAttributeChangedSignal("ChairTransition"):Connect(checkChair))
  checkChair()
 end
 player.CharacterAdded:Connect(function(character)
  task.spawn(watchCharacter,character)
  dismiss(player)
  local state=states[player]
  if state then state.position=nil state.nextAt=os.clock()+random:NextNumber(8,14) end
 end)
 if player.Character then task.spawn(watchCharacter,player.Character) end
end
Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(function(player) dismiss(player) states[player]=nil end)
for _,player in Players:GetPlayers() do setup(player) end
remote.OnServerEvent:Connect(function(player,action,camera,fov,aspect)
 if action~="View" or chairBlocked(player) then return end
 local state=states[player]
 if not state or player:GetAttribute("SlendrinaLocked") then return end
 if typeof(camera)~="CFrame" or typeof(fov)~="number" or typeof(aspect)~="number" then return end
 local now=os.clock()
 if now-state.lastPacket<0.12 then return end
 state.lastPacket=now
 local character=player.Character
 local head=character and character:FindFirstChild("Head")
 if not head or camera.Position.Magnitude~=camera.Position.Magnitude or (camera.Position-head.Position).Magnitude>22 or fov~=fov or aspect~=aspect then return end
 state.camera=camera state.fov=math.clamp(fov,30,100) state.aspect=math.clamp(aspect,0.4,4) state.lastView=now
end)
local function spawnAppearance(player,state,character,root)
 if chairBlocked(player) or player:GetAttribute("SlendrinaLocked") or player:GetAttribute("SlendrinaDying") then return end
 player:SetAttribute("SlendrinaSpawnAttempts",(player:GetAttribute("SlendrinaSpawnAttempts") or 0)+1)
 local generation = state.generation or 0
 local target=placement.Find(template,root.Position,state.camera,state.fov,state.aspect,{character,template,folder},random)
 if not target then player:SetAttribute("SlendrinaSpawnStatus","NoSafePlacement") state.nextAt=os.clock()+random:NextNumber(2,4) return end
 local model=template:Clone()
 model.Name="Slendrina_"..player.UserId
 model:SetAttribute("OwnerUserId",player.UserId)
 model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 for _,item in model:GetDescendants() do
  if item:IsA("BasePart") then
   item:SetAttribute("AppearanceTransparency",item.Transparency)
   item.Transparency=1 item.Anchored=true item.CanCollide=false item.CanTouch=false item.CanQuery=true
  elseif item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") or item:IsA("Highlight") then
   item:SetAttribute("AppearanceEnabled",item.Enabled) item.Enabled=false
  elseif item:IsA("BaseScript") then item.Enabled=false end
 end
 model:PivotTo(target)
 local facing=placement.FacePlayer(model,root.Position,{character,template,folder,model})
 if not facing then model:Destroy() state.nextAt=os.clock()+random:NextNumber(2,4) return end
 model:PivotTo(facing)
 local finalBox,finalSize=model:GetBoundingBox()
 if placement.BoxInView(finalBox,finalSize,state.camera,state.fov,state.aspect) then model:Destroy() state.nextAt=os.clock()+2 return end
 if states[player] ~= state or player.Character ~= character or root.Parent ~= character or (state.generation or 0) ~= generation or chairBlocked(player) or player:GetAttribute("SlendrinaLocked") or player:GetAttribute("SlendrinaDying") then model:Destroy() return end
 model.Parent=folder
 player:SetAttribute("SlendrinaSpawnStatus","Visible")
 state.model=model state.expires=os.clock()+random:NextNumber(22,32) state.seen=false state.lostAt=nil
end
local elapsed=0
RunService.Heartbeat:Connect(function(dt)
 elapsed+=dt if elapsed<0.25 then return end elapsed=0
 local now=os.clock()
 for player,state in states do
  local character=player.Character
  local humanoid=character and character:FindFirstChildOfClass("Humanoid")
  local root=character and character:FindFirstChild("HumanoidRootPart")
  if not humanoid or not root or humanoid.Health<=0 then continue end
  if state.position then
   local delta=root.Position-state.position
   local distance=Vector3.new(delta.X,0,delta.Z).Magnitude
   state.traveled+=math.min(distance,4)
   if distance>0.05 then state.lastMoved=now end
  end
  state.position=root.Position
  if player:GetAttribute("SlendrinaLocked") or player:GetAttribute("SlendrinaDying") then continue end
  if (player:GetAttribute("GameStarted") ~= true or player:GetAttribute("GamePaused")) then
   if state.model then dismiss(player) end
   state.traveled=0
   state.nextAt=now+6
   player:SetAttribute("SlendrinaSpawnStatus","Menu")
   continue
  end
  if chairBlocked(player) then
   if state.model then dismiss(player) end
   state.traveled=0
   player:SetAttribute("SlendrinaSpawnStatus","Seated")
   continue
  end
  if package:GetAttribute("Enabled")==false or package:GetAttribute("TeleportEnabled")==false then if state.model then dismiss(player) end continue end
  if not state.camera or now-state.lastView>1 then player:SetAttribute("SlendrinaSpawnStatus","WaitingForView") continue end
  if not state.model then player:SetAttribute("SlendrinaSpawnStatus",now<state.nextAt and "Cooldown" or state.traveled<4 and "WaitingForMovement" or "Ready") end
  if state.model then
   if not state.model.Parent then state.model=nil state.nextAt=now+12 continue end
   if not state.seen then
 local modelPos=state.model:GetPivot().Position
 local TooFarAway=Vector3.new(modelPos.X-root.Position.X,0,modelPos.Z-root.Position.Z).Magnitude>16
 if TooFarAway then dismiss(player) state.nextAt=now+1 continue end
    local facing=placement.FacePlayer(state.model,root.Position,{character,template,folder})
    if not facing then dismiss(player) continue end
    state.model:PivotTo(facing)
   end
   local box,size=state.model:GetBoundingBox()
   local visible=placement.BoxInView(box,size,state.camera,state.fov,state.aspect) and gaze.Find(state.camera.Position,state.camera.LookVector,character,85,nil,state.model)~=nil
   if visible then state.seen=true state.lostAt=nil
   elseif state.seen then
    state.lostAt=state.lostAt or now
    if now-state.lostAt>=0.35 then dismiss(player) end
   elseif now>=state.expires then dismiss(player) end
  elseif now>=state.nextAt and state.traveled>=4 and now-(state.lastMoved or 0)<3 and not humanoid.SeatPart and not player:GetAttribute("ChairTransition") then
   spawnAppearance(player,state,character,root)
  end
 end
end)
