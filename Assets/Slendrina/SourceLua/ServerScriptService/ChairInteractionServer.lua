local function interactionTarget(seat)
 local prompt=seat:FindFirstChild("SitPrompt")
 local ref=prompt and prompt:FindFirstChild("InteractionTarget")
 return ref and ref.Value or (seat.Parent~=workspace and seat.Parent or seat)
end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local remote = ReplicatedStorage:WaitForChild("ChairStandUp")
local seats = {}
local holds = {}
local lastStand = {}
local busy = {}
local reserved = {}
local activeTransitions={}
local function cancelTransition(player)
 local record=activeTransitions[player]
 activeTransitions[player]=nil
 if record then
  if record.tween then record.tween:Cancel() end
  if record.root.Parent then record.root.CFrame=record.frame record.root.Anchored=record.anchored end
  if record.cleanup then record.cleanup() end
 end
 busy[player]=nil
 for _,pending in holds do pending[player]=nil end
 player:SetAttribute("ChairTransition",false)
 if player.Parent then remote:FireClient(player,"Cancel") end
end
ReplicatedStorage:WaitForChild("SlendrinaEncounter"):WaitForChild("ResetChairForMenu").OnInvoke=cancelTransition
local function transition(player, root, target, callback, cleanup, rootTarget, kind)
 busy[player] = true
 player:SetAttribute("ChairTransition",true)
 local anchored = root.Anchored
 local record={root=root,anchored=anchored,frame=root.CFrame,cleanup=cleanup}
 activeTransitions[player]=record
 root.Anchored = true
 root.AssemblyLinearVelocity = Vector3.zero
 remote:FireClient(player,"Begin",target,1.5,kind)
 if rootTarget then
  local tween = game:GetService("TweenService"):Create(root,TweenInfo.new(1.5,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{CFrame=rootTarget})
  record.tween=tween
  tween:Play()
 end
 task.delay(1.5,function()
  if activeTransitions[player]~=record then return end
  activeTransitions[player]=nil
  local character = player.Character
  local humanoid = character and character:FindFirstChildOfClass("Humanoid")
  if root.Parent == character and humanoid and humanoid.Health > 0 then
   root.Anchored = anchored
   local ok,err = pcall(callback)
   if not ok then warn(err) end
  end
  if root.Parent then root.Anchored = anchored end
  busy[player] = nil
  player:SetAttribute("ChairTransition",false)
  if cleanup then cleanup() end
  if player.Parent then remote:FireClient(player,"Finish") end
 end)
end
local function characterAdded(character)
 local humanoid = character:WaitForChild("Humanoid")
 humanoid.JumpPower = 0
 humanoid.JumpHeight = 0
 humanoid.AutoJumpEnabled = false
 humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
end
local function playerAdded(player)
 player.CameraMode = Enum.CameraMode.LockFirstPerson
 player.CharacterAdded:Connect(characterAdded)
 if player.Character then task.spawn(characterAdded, player.Character) end
end
Players.PlayerAdded:Connect(playerAdded)
for _,player in Players:GetPlayers() do playerAdded(player) end
local function valid(player, seat)
 if player:GetAttribute("GameStarted")~=true or player:GetAttribute("GamePaused") or player:GetAttribute("SlendrinaActive") or player:GetAttribute("SlendrinaDying") or player:GetAttribute("SlendrinaLocked") then return end
 local character = player.Character
 local humanoid = character and character:FindFirstChildOfClass("Humanoid")
 local root = character and character:FindFirstChild("HumanoidRootPart")
 if not humanoid or not root or humanoid.Health <= 0 or humanoid.Sit or humanoid.SeatPart or seat.Occupant or busy[player] or reserved[seat] then return end
 if (root.Position - seat.Position).Magnitude > 9 then return end
 if os.clock() - (lastStand[player] or 0) < 1 then return end
 local params = RaycastParams.new()
 params.FilterType = Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances = {character, interactionTarget(seat)}
 params.RespectCanCollide = true
 local hit = workspace:Raycast(root.Position, seat.Position - root.Position, params)
 if hit then return end
 return humanoid
end
for _,seat in workspace:GetDescendants() do
 if seat:IsA("Seat") and seat:GetAttribute("HoldChair") then
  seats[seat] = true
  local prompt = seat:WaitForChild("SitPrompt")
  prompt.HoldDuration = 2
  prompt.KeyboardKeyCode = Enum.KeyCode.E
  prompt.Style = Enum.ProximityPromptStyle.Custom
  local pending = {}
  holds[seat] = pending
  prompt.PromptButtonHoldBegan:Connect(function(player)
   if valid(player, seat) then pending[player] = os.clock() end
  end)
  prompt.PromptButtonHoldEnded:Connect(function(player)
   local started = pending[player]
   task.delay(0.15, function() if pending[player] == started then pending[player] = nil end end)
  end)
  prompt.Triggered:Connect(function(player)
   local started = pending[player]
   pending[player] = nil
   if not started or os.clock() - started < 1.85 then return end
   local humanoid = valid(player, seat)
   if humanoid then
    local root = humanoid.Parent:FindFirstChild("HumanoidRootPart")
    reserved[seat] = player
    prompt.Enabled = false
    local head = humanoid.Parent:FindFirstChild("Head")
    local eyeHeight = head and (head.Position.Y - root.Position.Y) or 1.5
    local position = seat.Position + Vector3.new(0,seat.Size.Y/2 + root.Size.Y/2 + 0.5 + eyeHeight,0)
    local target = CFrame.lookAt(position,position + seat.CFrame.LookVector)
    transition(player,root,target,function()
     if seat.Parent and not seat.Occupant then seat:Sit(humanoid) end
    end,function()
     reserved[seat] = nil
     if prompt.Parent then prompt.Enabled = seat.Occupant == nil end
    end,seat.CFrame * CFrame.new(0,seat.Size.Y/2 + root.Size.Y/2 + 0.5,0),"Sit")
   end
  end)
  seat:GetPropertyChangedSignal("Occupant"):Connect(function()
   prompt.Enabled = seat.Occupant == nil and not reserved[seat]
   table.clear(pending)
  end)
 end
end
RunService.Heartbeat:Connect(function()
 for seat,pending in pairs(holds) do
  for player,started in pairs(pending) do
   if os.clock() - started > 8 or not valid(player, seat) then pending[player] = nil end
  end
 end
end)
remote.OnServerEvent:Connect(function(player)
 if player:GetAttribute("GameStarted")~=true or player:GetAttribute("GamePaused") then return end
 if player:GetAttribute("SlendrinaDying") or player:GetAttribute("SlendrinaLocked") then return end
 local character = player.Character
 local humanoid = character and character:FindFirstChildOfClass("Humanoid")
 local root = character and character:FindFirstChild("HumanoidRootPart")
 local seat = humanoid and humanoid.SeatPart
 if not root or not seat or not seats[seat] or busy[player] then return end
 if os.clock() - (lastStand[player] or 0) < 0.8 then return end
 lastStand[player] = os.clock()
 local params = RaycastParams.new()
 params.FilterType = Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances = {character, interactionTarget(seat)}
 params.RespectCanCollide = true
 local destination
 for _,offset in ipairs({Vector3.new(0,2,-4.5),Vector3.new(4.5,2,0),Vector3.new(-4.5,2,0),Vector3.new(0,2,-6),Vector3.new(6,2,0),Vector3.new(-6,2,0),Vector3.new(0,2,4.5),Vector3.new(0,2,-8),Vector3.new(0,2,-10)}) do
  local point = seat.CFrame:PointToWorldSpace(offset)
  local floor = workspace:Raycast(point,Vector3.new(0,-10,0),params)
  if floor and floor.Normal.Y > 0.5 then
   local position = floor.Position + Vector3.new(0,humanoid.HipHeight + root.Size.Y / 2 + 0.15,0)
   local overlap = OverlapParams.new()
   overlap.FilterType = Enum.RaycastFilterType.Exclude
   overlap.FilterDescendantsInstances = {character}
   local blocked = false
   for _,part in workspace:GetPartBoundsInBox(CFrame.new(floor.Position + Vector3.new(0,1.9,0)),Vector3.new(1.8,3.5,1.8),overlap) do
    if part.CanCollide then blocked = true break end
   end
   if not blocked then destination = position break end
  end
 end
 if not destination then return end
 local head = character:FindFirstChild("Head")
 local eyeHeight = head and (head.Position.Y-root.Position.Y) or 1.5
 local eye = destination + Vector3.new(0,eyeHeight,0)
 local target = CFrame.lookAt(eye,eye+seat.CFrame.LookVector)
 transition(player,root,target,function()
 humanoid.Sit = false
 local weld = seat:FindFirstChild("SeatWeld")
 if weld then weld:Destroy() end
 root.CFrame = CFrame.lookAt(destination, destination + seat.CFrame.LookVector)
 root.AssemblyLinearVelocity = Vector3.zero
 humanoid:ChangeState(Enum.HumanoidStateType.Running)
 end,nil,nil,"Stand")
end)
Players.PlayerRemoving:Connect(function(player)
 cancelTransition(player)
 lastStand[player] = nil
 for _,pending in pairs(holds) do pending[player] = nil end
end)

