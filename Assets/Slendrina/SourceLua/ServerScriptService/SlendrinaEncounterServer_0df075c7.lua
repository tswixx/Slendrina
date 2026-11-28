local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local package = game:GetService("ReplicatedStorage"):WaitForChild("SlendrinaEncounter")
local remote = package:WaitForChild("EncounterEvent")
local states = {}
local targets=require(package:WaitForChild("EncounterTargets"))
task.spawn(function()
 pcall(function() game:GetService("ContentProvider"):PreloadAsync({package.EncounterSound,package.FallImpactSound}) end)
end)
local function setting(name, fallback)
 local value = package:GetAttribute(name)
 return typeof(value) == "number" and value or fallback
end
local gaze = require(package:WaitForChild("BodyGaze"))
local motion = require(package:WaitForChild("FallMotion"))
local function chairBlocked(player)
 if (player:GetAttribute("GameStarted") ~= true or player:GetAttribute("GamePaused")) then return true end
 local character = player.Character
 local humanoid = character and character:FindFirstChildOfClass("Humanoid")
 return player:GetAttribute("ChairTransition") == true or player:GetAttribute("ChairCameraPhase") == "Moving" or (character and character:GetAttribute("ChairTransition") == true) or (humanoid and (humanoid.Sit or humanoid.SeatPart ~= nil or humanoid:GetState() == Enum.HumanoidStateType.Seated)) or false
end
local function validGaze(player,origin,direction)
 if chairBlocked(player) then return false end
 if package:GetAttribute("Enabled") == false or player:GetAttribute("ChairTransition") or player:GetAttribute("SlendrinaDying") then return false end
 if typeof(origin) ~= "Vector3" or typeof(direction) ~= "Vector3" then return false end
 if origin.Magnitude ~= origin.Magnitude or direction.Magnitude ~= direction.Magnitude or origin.Magnitude == math.huge then return false end
 if math.abs(direction.Magnitude-1) > 0.1 then return false end
 local character = player.Character
 local humanoid = character and character:FindFirstChildOfClass("Humanoid")
 local head = character and character:FindFirstChild("Head")
 if not humanoid or humanoid.Health <= 0 or not head or (origin-head.Position).Magnitude > 22 then return false end
 local state = states[player]
 return gaze.Find(origin,direction,character,state and state.looking and 85 or setting("StareAngle",22),nil,targets.Get(player)) ~= nil
end
local function releaseLock(player,state,respawning)
 if not state then return end
 state.cancelled = true
 if state.impactSound then state.impactSound:Stop() state.impactSound:Destroy() end
 if state.connections then for _,connection in state.connections do connection:Disconnect() end end
 if state.tweens then for _,tween in state.tweens do tween:Cancel() end end
 if state.tools then for tool,enabled in state.tools do if tool.Parent then tool.Enabled = enabled end end end
 local character = player.Character
 if character and character == state.character then
  local humanoid = character:FindFirstChildOfClass("Humanoid")
  local root = character:FindFirstChild("HumanoidRootPart")
  if humanoid and humanoid.Health > 0 and state.saved then
   humanoid.WalkSpeed = state.saved.speed
   humanoid.AutoRotate = state.saved.rotate
   humanoid.JumpPower = state.saved.jumpPower
   humanoid.JumpHeight = state.saved.jumpHeight
   if root then root.CFrame = state.saved.frame root.Anchored = state.saved.anchored end
   for joint,c0 in state.saved.joints do if joint.Parent then joint.C0 = c0 end end
   for part,collide in state.saved.collisions do if part.Parent then part.CanCollide = collide end end
   local animate = character:FindFirstChild("Animate")
   if animate and state.saved.animate ~= nil then animate.Enabled = state.saved.animate end
  end
 end
 player:SetAttribute("SlendrinaLocked",false)
 player:SetAttribute("SlendrinaDying",false)
 if not (respawning and state.dead) then remote:FireClient(player,"Cancel") end
 package.AppearanceControl:Fire("Dismiss",player)
end
package:WaitForChild("ResetEncounterForMenu").OnInvoke=function(player)
 releaseLock(player,states[player])
 states[player]={exposure=0,lastPacket=0,lastSeen=0,looking=false,dead=false}
end
local function acquire(player,state)
 if chairBlocked(player) then return end
 local character = player.Character
 local humanoid = character and character:FindFirstChildOfClass("Humanoid")
 local root = character and character:FindFirstChild("HumanoidRootPart")
 if not humanoid or not root or humanoid.Health <= 0 then return end
 state.character = character
 local sound=package.EncounterSound
 local length=sound.TimeLength/math.max(sound.PlaybackSpeed,0.1)
 state.collapseAt=math.clamp(player:GetAttribute("EncounterStareSeconds") or setting("StareSeconds",3),2,6)
 state.acquiredAt=os.clock()
 state.healthAtAcquire=humanoid.Health
 state.locked = true
 state.cancelled = false
 state.connections = {}
 state.tools = {}
 state.tweens = {}
 local animate = character:FindFirstChild("Animate")
 state.saved = {speed=humanoid.WalkSpeed,rotate=humanoid.AutoRotate,jumpPower=humanoid.JumpPower,jumpHeight=humanoid.JumpHeight,anchored=root.Anchored,frame=root.CFrame,joints={},collisions={},animate=animate and animate.Enabled}
 for _,item in character:GetDescendants() do
  if item:IsA("Motor6D") then state.saved.joints[item] = item.C0 end
  if item:IsA("BasePart") then state.saved.collisions[item] = item.CanCollide end
 end
 player:SetAttribute("SlendrinaLocked",true)
 root.Anchored = true
 root.AssemblyLinearVelocity = Vector3.zero
 root.AssemblyAngularVelocity = Vector3.zero
 humanoid.WalkSpeed = 0
 humanoid.AutoRotate = false
 humanoid.JumpPower = 0
 humanoid.JumpHeight = 0
 humanoid.Jump = false
 humanoid:UnequipTools()
 local function disableTool(tool)
  if tool:IsA("Tool") and state.tools[tool] == nil then
   state.tools[tool] = tool.Enabled
   tool.Enabled = false
   table.insert(state.connections,tool:GetPropertyChangedSignal("Enabled"):Connect(function() if state.locked and not state.cancelled and tool.Enabled then tool.Enabled = false end end))
  end
 end
 for _,item in character:GetChildren() do disableTool(item) end
 local backpack = player:FindFirstChildOfClass("Backpack")
 if backpack then
  for _,item in backpack:GetChildren() do disableTool(item) end
  table.insert(state.connections,backpack.ChildAdded:Connect(disableTool))
 end
 table.insert(state.connections,character.ChildAdded:Connect(function(item) disableTool(item) if item:IsA("Tool") then task.defer(function() if not state.cancelled then humanoid:UnequipTools() end end) end end))
 local model=targets.Get(player)
 local others=false
 for other,s in states do if other~=player and s.locked and not s.cancelled then others=true break end end
 if model then
  local _,_,front=require(package.FaceFraming).Get(model)
  local direction=(state.gazeOrigin or root.Position)-model.Head.Position
  direction=Vector3.new(direction.X,0,direction.Z)
  if front and direction.Magnitude>0.01 then
   direction=direction.Unit
   local yaw=math.atan2(direction.X,direction.Z)-math.atan2(front.X,front.Z)
   local from=model:GetPivot()
   local target=CFrame.new(from.Position)*CFrame.Angles(0,yaw,0)*from.Rotation
   task.spawn(function()
    local started=os.clock()
    while model.Parent and not state.cancelled do
     local t=math.clamp((os.clock()-started)/0.35,0,1)
     model:PivotTo(from:Lerp(target,t*t*(3-2*t)))
     if t>=1 then break end
     RunService.Heartbeat:Wait()
    end
   end)
  end
 end
 remote:FireClient(player,"Acquire",state.collapseAt)
end
local function collapse(player)
 local character = player.Character
 local humanoid = character and character:FindFirstChildOfClass("Humanoid")
 local root = character and character:FindFirstChild("HumanoidRootPart")
 if not humanoid or not root or humanoid.Health <= 0 then return end
 player:SetAttribute("SlendrinaDying",true)
 humanoid.BreakJointsOnDeath = false
 humanoid.AutoRotate = false
 humanoid.WalkSpeed = 0
 humanoid.Jump = false
 local seat = humanoid.SeatPart
 if seat then
  humanoid.Sit = false
  local weld = seat:FindFirstChild("SeatWeld")
  if weld then weld:Destroy() end
 end
 root.Anchored = true
 root.AssemblyLinearVelocity = Vector3.zero
 root.AssemblyAngularVelocity = Vector3.zero
 local state = states[player]
 state.audioDone = false
 local duration = setting("CollapseDuration",1.4)
 remote:FireClient(player,"Collapse",duration)
 local impactDone = false
 local fallDone = false
 task.spawn(function()
  local audio = package:FindFirstChild("EncounterSound")
  local length = audio and audio.TimeLength/math.max(audio.PlaybackSpeed,0.1) or 0
  local deadline = os.clock()+math.max(setting("CollapseDuration",1.4)+setting("ImpactSettleDuration",.85)+1,math.clamp(length+1,3,8))
  while not state.cancelled and player.Character == character and humanoid.Health > 0 and (not fallDone or not impactDone or not state.audioDone) and os.clock() < deadline do task.wait(0.05) end
  if state.cancelled or player.Character ~= character or not humanoid.Parent or humanoid.Health <= 0 then return end
  remote:FireClient(player,"Blackout")
  task.wait(0.5)
  if not state.cancelled and player.Character == character and humanoid.Parent then humanoid.Health = 0 end
 end)
 task.delay(0.2,function()
  if state.cancelled or player.Character ~= character or not root.Parent then return end
  local animate = character:FindFirstChild("Animate")
  if animate and animate:IsA("BaseScript") then animate.Enabled = false end
  local animator = humanoid:FindFirstChildOfClass("Animator")
  if animator then for _,track in animator:GetPlayingAnimationTracks() do track:Stop(0.1) end end
  for _,part in character:GetDescendants() do
   if part:IsA("BasePart") then part.CanCollide = false end
  end
  local offsets = {
   Neck = CFrame.Angles(math.rad(18),0,math.rad(-12)),
   Waist = CFrame.Angles(math.rad(25),0,math.rad(12)),
   LeftShoulder = CFrame.Angles(math.rad(-35),0,math.rad(-30)),
   RightShoulder = CFrame.Angles(math.rad(-20),0,math.rad(35)),
   LeftHip = CFrame.Angles(math.rad(-20),0,0),
   RightHip = CFrame.Angles(math.rad(-35),0,0),
   LeftKnee = CFrame.Angles(math.rad(45),0,0),
   RightKnee = CFrame.Angles(math.rad(65),0,0),
   ["Left Shoulder"] = CFrame.Angles(math.rad(-35),0,math.rad(-30)),
   ["Right Shoulder"] = CFrame.Angles(math.rad(-20),0,math.rad(35)),
   ["Left Hip"] = CFrame.Angles(math.rad(-20),0,0),
   ["Right Hip"] = CFrame.Angles(math.rad(-35),0,0)
  }
  for _,joint in character:GetDescendants() do
   if joint:IsA("Motor6D") and offsets[joint.Name] then
    local tween=TweenService:Create(joint,TweenInfo.new(duration,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{C0=joint.C0*offsets[joint.Name]})
    table.insert(state.tweens,tween)
    tween:Play()
   end
  end
  local params = RaycastParams.new()
  params.FilterType = Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances = {character}
  local origin = root.Position
  local forward = Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
  if forward.Magnitude < 0.1 then forward = Vector3.new(0,0,-1) else forward = forward.Unit end
  local floorOrigin = origin + (seat and forward*3.5 or Vector3.zero)
  local floor = workspace:Raycast(floorOrigin+Vector3.new(0,2,0),Vector3.new(0,-30,0),params)
  local floorY = floor and floor.Position.Y or origin.Y-3
  local position = Vector3.new(floorOrigin.X,floorY+0.85,floorOrigin.Z)
  local final = CFrame.lookAt(position,position+forward)*CFrame.Angles(math.rad(82),0,math.rad(12))
  local from = root.CFrame
  local head = character:FindFirstChild("Head")
  local headOffset = head and from:PointToObjectSpace(head.Position) or Vector3.new(0,1.5,0)
  local duration = setting("CollapseDuration",1.05)
  local settleDuration = setting("ImpactSettleDuration",0.85)
  local startTime = workspace:GetServerTimeNow()+0.12
  local sound = package.FallImpactSound:Clone()
  state.impactSound = sound
  sound.Looped = false
  sound.Parent = root
  task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({sound}) end) end)
  remote:FireClient(player,"FallPath",{from=from,finish=final,headOffset=headOffset,floorY=floorY,startTime=startTime,duration=duration,settleDuration=settleDuration,forward=forward})
  local impacted = false
  local connection
  connection = RunService.Heartbeat:Connect(function()
   if state.cancelled or player.Character ~= character or not root.Parent then connection:Disconnect() return end
   local elapsed = workspace:GetServerTimeNow()-startTime
   local frame,rebound,contact,settled = motion.Sample(from,final,elapsed,duration,settleDuration)
   root.CFrame = frame
   local lowest = math.huge
   for _,part in character:GetDescendants() do
    if part:IsA("BasePart") and part ~= root and not part:FindFirstAncestorOfClass("Accessory") then
     local half = (math.abs(part.CFrame.RightVector.Y)*part.Size.X+math.abs(part.CFrame.UpVector.Y)*part.Size.Y+math.abs(part.CFrame.LookVector.Y)*part.Size.Z)*0.5
     lowest = math.min(lowest,part.Position.Y-half)
    end
   end
   if lowest < math.huge then
    local correction = floorY+0.04+(contact and rebound or 0)-lowest
    root.CFrame += Vector3.new(0,contact and correction or math.max(0,correction),0)
   end
   if contact and not impacted then
    impacted = true
    task.spawn(function()
     local finished = false
     local ended = sound.Ended:Connect(function() finished = true end)
     sound:Play()
     local loadDeadline = os.clock()+8
     while sound.Parent and sound.SoundId ~= "" and not sound.IsLoaded and os.clock() < loadDeadline do task.wait(0.05) end
     if sound.IsLoaded then
      local deadline = os.clock()+math.max(0,sound.TimeLength-sound.TimePosition)/math.max(sound.PlaybackSpeed,0.1)+3
      while sound.Parent and not finished and os.clock() < deadline do task.wait(0.05) end
     end
     ended:Disconnect()
     impactDone = true
     Debris:AddItem(sound,1)
    end)
   end
   if settled then
    fallDone = true
    connection:Disconnect()
   end
  end)

 end)
end
-- The escape threshold has to follow the shared resistance module. It was
-- hardcoded to 36, so lowering the module's difficulty silently made every
-- escape invalid and left the player locked in the grab, camera and all.
local DragResistance = require(game:GetService("ReplicatedStorage"):WaitForChild("SlendrinaEncounter"):WaitForChild("DragResistance"))
local function escapeThreshold()
	local need = tonumber(DragResistance.RequiredDistance) or 36
	return math.max(need * 0.9, 0.01)
end

remote.OnServerEvent:Connect(function(player,action,origin,direction)
 if action == "Escape" then
  local state=states[player]
  if state and state.locked and not state.dead and os.clock()-(state.acquiredAt or os.clock())>=0.25 and (origin==1 or origin==-1) and typeof(direction)=="number" and direction==direction and direction>=escapeThreshold() and direction<=10000 then
   releaseLock(player,state)
   states[player]={exposure=0,lastPacket=0,lastSeen=0,looking=false,dead=false}
  end
  return
 end
 if action == "AudioFinished" then
  local state = states[player]
  if state and state.dead then state.audioDone = true end
  return
 end
 if action ~= "Gaze" then return end
 local state = states[player]
 if not state or state.dead or state.locked then return end
 local now = os.clock()
 if now-state.lastPacket < 0.06 then return end
 state.lastPacket = now
 state.looking = validGaze(player,origin,direction)
 state.lastSeen = now
 state.gazeOrigin = origin
 if state.looking then acquire(player,state) end
end)
local function setup(player)
 local function reset()
  releaseLock(player,states[player],true)
  states[player] = {exposure=0,lastPacket=0,lastSeen=0,looking=false,dead=false}
  player:SetAttribute("SlendrinaDying",false)
 end
 player.CharacterAdded:Connect(reset)
 reset()
end
Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(function(player)
 local state=states[player]
 if state then state.cancelled=true if state.connections then for _,connection in state.connections do connection:Disconnect() end end end
 states[player] = nil
end)
for _,player in Players:GetPlayers() do setup(player) end
RunService.Heartbeat:Connect(function(dt)
 for player,state in pairs(states) do
  local character = player.Character
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  local model = targets.Get(player)
  if state.locked and (player:GetAttribute("GameStarted")~=true or player:GetAttribute("GamePaused") or package:GetAttribute("Enabled") == false or not model or not model:FindFirstChild("Head") or not humanoid or (humanoid.Health <= 0 and not state.dead)) then
   releaseLock(player,state)
   states[player] = {exposure=0,lastPacket=0,lastSeen=0,looking=false,dead=false}
  elseif state.locked and not state.dead then
   local root = character:FindFirstChild("HumanoidRootPart")
   if root then root.Anchored = true root.AssemblyLinearVelocity = Vector3.zero end
   humanoid.WalkSpeed = 0
   humanoid.Jump = false
   humanoid.AutoRotate = false
   state.exposure = math.min(state.exposure+math.min(dt,0.1),state.collapseAt)
   humanoid.Health=math.min(humanoid.Health,math.max(1,state.healthAtAcquire*(1-state.exposure/state.collapseAt)))
   if state.exposure >= state.collapseAt then state.dead = true collapse(player) end
  end
 end
end)
