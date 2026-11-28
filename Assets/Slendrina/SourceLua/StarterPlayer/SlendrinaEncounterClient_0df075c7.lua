local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContextActionService = game:GetService("ContextActionService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local package = game:GetService("ReplicatedStorage"):WaitForChild("SlendrinaEncounter")
local remote = package:WaitForChild("EncounterEvent")
local random = Random.new()
local exposure = 0
local stareDuration = 3
local dying = false
local previousRaw
local sampleTime = 0
local noiseTime = 0
local gaze = require(package:WaitForChild("BodyGaze"))
local audioStarted = false
local audioFinished = false
local modeFrom
local modeElapsed = 0
local fallStart
local fallFrom
local fallDuration = 1.4
local fallForward = Vector3.new(0,0,-1)
local motion = require(package:WaitForChild("FallMotion"))
local fallPath
local committed = false
local pendingRespawnFade = false
local targets = require(package:WaitForChild("EncounterTargets"))
local viewTime = 0
local resistance=require(package:WaitForChild("DragResistance"))
local dragState=resistance.New()
local dragOffset=Vector2.zero
local touchMotion = Vector2.zero
local lookStick = Vector2.zero
local escapeRequested = false
local returnCameraFrom
local returnElapsed = 0
local observedAppearances = setmetatable({},{__mode="k"})
local mouseMotion=Vector2.zero
UserInputService.InputChanged:Connect(function(input)
 if input.UserInputType==Enum.UserInputType.MouseMovement then
  if committed and not dying then resistance.AddInput(dragState,Vector2.new(input.Delta.X,input.Delta.Y)) end
  return
 end
 if input.KeyCode == Enum.KeyCode.Thumbstick2 then lookStick=Vector2.new(input.Position.X,-input.Position.Y)
 elseif input.UserInputType == Enum.UserInputType.Touch then touchMotion+=Vector2.new(input.Delta.X,input.Delta.Y) end
end)
local function syncAppearances()
 local folder=workspace:FindFirstChild("SlendrinaAppearances")
 if not folder then return end
 for _,model in folder:GetChildren() do
  if model:GetAttribute("OwnerUserId")~=nil and not observedAppearances[model] then
   observedAppearances[model]=true
   if model:GetAttribute("OwnerUserId")==player.UserId then
    local function show(item)
     if item:IsA("BasePart") then
      local value=item:GetAttribute("AppearanceTransparency")
      if value~=nil then item.Transparency=value item.LocalTransparencyModifier=0 else local connection connection=item:GetAttributeChangedSignal("AppearanceTransparency"):Connect(function() connection:Disconnect() show(item) end) end
     elseif item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") or item:IsA("Highlight") then
      local value=item:GetAttribute("AppearanceEnabled") if value~=nil then item.Enabled=value else local connection connection=item:GetAttributeChangedSignal("AppearanceEnabled"):Connect(function() connection:Disconnect() show(item) end) end
     end
    end
    for _,item in model:GetDescendants() do show(item) end
    model.DescendantAdded:Connect(show)
   end
  end
 end
end

local framing = require(package:WaitForChild("FaceFraming"))
local acquireCameraFrom
local acquireCameraTime = 0
local approachDirection
local fallFloorY
local fallLanding
local controlSnapshot
local controls
local hidden = {}
local hiddenEffects = {}
local safeCamera = require(package:WaitForChild("SafeCamera"))
local character
local humanoid
local gui = Instance.new("ScreenGui")
gui.Name = "SlendrinaVisuals"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.None
gui.DisplayOrder = 1000
gui.Parent = player:WaitForChild("PlayerGui")
local stareFrame = require(package:WaitForChild("StareFrame")).Create(gui)
local blackout = Instance.new("Frame")
blackout.Name = "Blackout"
blackout.Size = UDim2.fromScale(1,1)
blackout.BorderSizePixel = 0
blackout.BackgroundColor3 = Color3.new(0,0,0)
blackout.BackgroundTransparency = 1
blackout.ZIndex = 10
blackout.Parent = gui
local noise = Instance.new("Frame")
noise.Name = "Static"
noise.Size = UDim2.fromScale(1,1)
noise.BackgroundTransparency = 1
noise.BorderSizePixel = 0
noise.ClipsDescendants = true
noise.Parent = gui
local flecks = {}
for i=1,300 do
 local fleck = Instance.new("Frame")
 local size = random:NextInteger(1,2)
 fleck.Size = UDim2.fromOffset(size,size)
 local shade = random:NextNumber() < 0.5 and 0 or 1
 fleck.BackgroundColor3 = Color3.new(shade,shade,shade)
 fleck.BorderSizePixel = 0
 fleck.BackgroundTransparency = 1
 fleck.Parent = noise
 flecks[i] = fleck
end
local blur = Instance.new("BlurEffect")
blur.Name = "SlendrinaBlur"
blur.Size = 0
local color = Instance.new("ColorCorrectionEffect")
color.Name = "SlendrinaDesaturation"
local encounterSound = package.EncounterSound:Clone()
encounterSound.Parent = SoundService
encounterSound.Looped = false
encounterSound.Ended:Connect(function() audioFinished = true end)
task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({encounterSound}) end) end)
local function setting(name,fallback)
 local value = package:GetAttribute(name)
 return typeof(value) == "number" and value or fallback
end
local cameraPreference=require(package:WaitForChild("SessionCamera"))
local function setEncounterActive(active)
 if player:GetAttribute("SlendrinaActive") == active then return end
 local camera = workspace.CurrentCamera
 if camera.CameraType == Enum.CameraType.Custom then modeFrom = camera.CFrame modeElapsed = 0 end
 player:SetAttribute("SlendrinaActive",active)
 local seat = humanoid and humanoid.SeatPart
 if active then return end
 cameraPreference.Apply()
end
local function updateNoise(intensity,dt)
 noise.Visible = intensity > 0.01
 noiseTime += dt
 if noise.Visible and noiseTime >= 1/24 then
  noiseTime = 0
  local width = math.max(1,math.floor(noise.AbsoluteSize.X))
  local height = math.max(1,math.floor(noise.AbsoluteSize.Y))
  for _,fleck in flecks do
   fleck.Position = UDim2.fromOffset(random:NextInteger(0,width),random:NextInteger(0,height))
   fleck.BackgroundTransparency = 1-intensity*random:NextNumber(0.25,0.8)
  end
 end
end
local audioConnections = {}
local function suppressDeathAudio()
 if not character then return end
 for _,sound in character:GetDescendants() do
  if (sound:IsA("Sound") or sound:IsA("AudioPlayer")) and sound.Name ~= "FallImpactSound" then
   sound.Volume = 0
   sound:Stop()
  end
 end
end
local function watchCharacterAudio(sound)
 if not (sound:IsA("Sound") or sound:IsA("AudioPlayer")) or sound.Name == "FallImpactSound" then return end
 local function quiet()
  if dying or player:GetAttribute("SlendrinaDying") then
   if sound.Volume ~= 0 then sound.Volume = 0 end
   sound:Stop()
  end
 end
 table.insert(audioConnections,sound:GetPropertyChangedSignal("Volume"):Connect(quiet))
 table.insert(audioConnections,sound:GetPropertyChangedSignal("IsPlaying"):Connect(function()
  if sound.IsPlaying then quiet() end
 end))
 quiet()
end
player:GetAttributeChangedSignal("SlendrinaDying"):Connect(function()
 if player:GetAttribute("SlendrinaDying") then suppressDeathAudio() end
end)
local function hideAvatar()
 if not character then return end
 for _,item in character:GetDescendants() do
  if item:IsA("BasePart") then
   if hidden[item] == nil then hidden[item] = item.LocalTransparencyModifier end
   item.LocalTransparencyModifier = 1
  elseif item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Beam") or item:IsA("Highlight") then
   if hiddenEffects[item] == nil then hiddenEffects[item] = item.Enabled end
   item.Enabled = false
  elseif item:IsA("ForceField") then
   if hiddenEffects[item] == nil then hiddenEffects[item] = item.Visible end
   item.Visible = false
  end
 end
 local arms = workspace.CurrentCamera:FindFirstChild("FirstPersonArms")
 if arms then for _,part in arms:GetDescendants() do if part:IsA("BasePart") then part.LocalTransparencyModifier = 1 end end end
end
local hiddenUi={}
local hiddenCore={}
local uiConnections={}
local savedMouseIcon
local function suppressUi()
 local starter=game:GetService("StarterGui")
 savedMouseIcon=UserInputService.MouseIconEnabled
 UserInputService.MouseIconEnabled=false
 for _,kind in Enum.CoreGuiType:GetEnumItems() do
  if kind~=Enum.CoreGuiType.All then
   local ok,value=pcall(function() return starter:GetCoreGuiEnabled(kind) end)
   if ok then hiddenCore[kind]=value pcall(function() starter:SetCoreGuiEnabled(kind,false) end) end
  end
 end
 local function hide(item)
  if item:IsA("ScreenGui") and item~=gui and item.Name~="GameSettings" and hiddenUi[item]==nil then
   hiddenUi[item]=item.Enabled
   item.Enabled=false
   table.insert(uiConnections,item:GetPropertyChangedSignal("Enabled"):Connect(function() if item.Enabled then item.Enabled=false end end))
  end
 end
 for _,item in player.PlayerGui:GetChildren() do hide(item) end
 table.insert(uiConnections,player.PlayerGui.ChildAdded:Connect(hide))
end
local function restoreUi()
 for _,connection in uiConnections do connection:Disconnect() end
 table.clear(uiConnections)
 for item,value in hiddenUi do if item.Parent then item.Enabled=value end end
 table.clear(hiddenUi)
 for kind,value in hiddenCore do pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(kind,value) end) end
 table.clear(hiddenCore)
 if savedMouseIcon~=nil then UserInputService.MouseIconEnabled=savedMouseIcon savedMouseIcon=nil end
end
local function releaseSequence()
 returnCameraFrom = committed and not dying and workspace.CurrentCamera.CFrame or nil
 returnElapsed = 0
 dragState=resistance.New()
 dragOffset=Vector2.zero
 escapeRequested = false
 committed = false
 dying = false
 fallPath = nil
 previousRaw = nil
 ContextActionService:UnbindAction("SlendrinaSequence")
 ContextActionService:UnbindAction("SlendrinaCollapse")
 local gameplay=player:GetAttribute("GameStarted")==true and not player:GetAttribute("SettingsOpen")
 if controls and gameplay then controls:Enable() end
 if controlSnapshot and gameplay then
  game:GetService("ProximityPromptService").Enabled = controlSnapshot.prompts
  UserInputService.MouseBehavior = controlSnapshot.mouse
  workspace.CurrentCamera.FieldOfView = controlSnapshot.fov
  pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,controlSnapshot.backpack) end)
 end
 restoreUi()
 controlSnapshot = nil
 for part,value in hidden do if part.Parent then part.LocalTransparencyModifier = value end end
 for effect,value in hiddenEffects do if effect.Parent then if effect:IsA("ForceField") then effect.Visible = value else effect.Enabled = value end end end
 table.clear(hidden)
 table.clear(hiddenEffects)
 encounterSound:Stop()
 exposure = 0
 stareFrame.Update(0,0,false)
 player:SetAttribute("SlendrinaEscapeProgress",0)
 blur.Size = 0
 color.Saturation = 0
 color.Contrast = 0
 blackout.BackgroundTransparency = 1
 noise.Visible = false
 setEncounterActive(false)
 local camera = workspace.CurrentCamera
 if humanoid then camera.CameraSubject = humanoid end
 if player:GetAttribute("GameStarted")==true and not player:GetAttribute("SettingsOpen") then camera.CameraType = Enum.CameraType.Custom end
end
local function stopForMenu()
 if player:GetAttribute("SettingsOpen") or player:GetAttribute("GameStarted")~=true then
  pendingRespawnFade=false
  releaseSequence()
  returnCameraFrom=nil
  modeFrom=nil
 end
end
player:GetAttributeChangedSignal("SettingsOpen"):Connect(stopForMenu)
player:GetAttributeChangedSignal("GameStarted"):Connect(stopForMenu)
local function beginSequence(duration)
 if player:GetAttribute("GameStarted") ~= true or player:GetAttribute("SettingsOpen") then return end
 stareDuration = typeof(duration) == "number" and duration or 3
 if committed or dying or not humanoid or humanoid.Health <= 0 or humanoid.Sit or humanoid.SeatPart or player:GetAttribute("ChairTransition") or player:GetAttribute("ChairCameraPhase")=="Moving" then return end
 committed = true
 returnCameraFrom = nil
 dragState=resistance.New()
 dragOffset=Vector2.zero
 escapeRequested = false
 acquireCameraFrom = workspace.CurrentCamera.CFrame
 acquireCameraTime = os.clock()
 local model = targets.Get(player)
 local face = model and model:FindFirstChild("Head")
 local direction = face and acquireCameraFrom.Position-face.Position or -acquireCameraFrom.LookVector
 approachDirection = Vector3.new(direction.X,0,direction.Z)
 if approachDirection.Magnitude < 0.01 then approachDirection = Vector3.new(0,0,1) else approachDirection = approachDirection.Unit end
 local backpack = true
 pcall(function() backpack = game:GetService("StarterGui"):GetCoreGuiEnabled(Enum.CoreGuiType.Backpack) end)
 controlSnapshot = {prompts=game:GetService("ProximityPromptService").Enabled,mouse=UserInputService.MouseBehavior,fov=workspace.CurrentCamera.FieldOfView,backpack=backpack}
 suppressUi()
 game:GetService("ProximityPromptService").Enabled = false
 UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
 pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false) end)
 local module = player.PlayerScripts:FindFirstChild("PlayerModule")
 if module then local ok,value = pcall(function() return require(module):GetControls() end) if ok then controls=value controls:Disable() end end
 ContextActionService:BindActionAtPriority("SlendrinaSequence",function() return Enum.ContextActionResult.Sink end,false,6000,Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,Enum.PlayerActions.CharacterJump,Enum.KeyCode.E,Enum.KeyCode.F,Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three,Enum.KeyCode.Four,Enum.KeyCode.Five,Enum.KeyCode.Six,Enum.KeyCode.Seven,Enum.KeyCode.Eight,Enum.KeyCode.Nine,Enum.KeyCode.Zero,Enum.KeyCode.ButtonA,Enum.KeyCode.ButtonB,Enum.KeyCode.ButtonX,Enum.KeyCode.ButtonY,Enum.KeyCode.ButtonR1,Enum.KeyCode.ButtonL1,Enum.UserInputType.MouseButton1,Enum.UserInputType.MouseButton2,Enum.UserInputType.MouseWheel)
 humanoid:Move(Vector3.zero)
 humanoid:UnequipTools()
 setEncounterActive(true)
 modeFrom = nil
 previousRaw = nil
 workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
 hideAvatar()
 local chairGui = player.PlayerGui:FindFirstChild("ChairControls")
 if chairGui then chairGui.Enabled = false end
 audioStarted = true
 audioFinished = false
 encounterSound.TimePosition = 0
 if encounterSound.SoundId ~= "" then encounterSound:Play() end
end
local function reset(newCharacter)
 local fadeOnSpawn=pendingRespawnFade
 pendingRespawnFade=false
 releaseSequence()
 for _,connection in audioConnections do connection:Disconnect() end
 table.clear(audioConnections)
 character = newCharacter
 humanoid = character:WaitForChild("Humanoid")
 dying = false
 audioStarted = false
 audioFinished = false
 fallStart = nil
 fallPath = nil
 acquireCameraFrom = nil
 fallFloorY = nil
 fallLanding = nil
 modeFrom = nil
 player:SetAttribute("SlendrinaActive",false)
 for _,sound in character:GetDescendants() do watchCharacterAudio(sound) end
 table.insert(audioConnections,character.DescendantAdded:Connect(watchCharacterAudio))
 noise.Visible = false
 exposure = 0
 previousRaw = nil
 blackout.BackgroundTransparency = 1
 blur.Size = 0
 color.Contrast = 0
 color.Saturation = 0
 encounterSound:Stop()
 ContextActionService:UnbindAction("SlendrinaCollapse")
 local camera = workspace.CurrentCamera
 camera.CameraSubject = humanoid
 if player:GetAttribute("GameStarted")==true and not player:GetAttribute("SettingsOpen") then camera.CameraType = Enum.CameraType.Custom end
 if fadeOnSpawn then blackout.BackgroundTransparency=0 task.delay(0.1,function() if not committed then TweenService:Create(blackout,TweenInfo.new(0.35,Enum.EasingStyle.Sine),{BackgroundTransparency=1}):Play() end end) end
end
player.CharacterAdded:Connect(reset)
if player.Character then task.spawn(reset,player.Character) end
remote.OnClientEvent:Connect(function(action,duration)
 if action == "Acquire" then beginSequence(duration) return end
 if action == "Cancel" then releaseSequence() return end
 if player:GetAttribute("GameStarted")~=true or player:GetAttribute("SettingsOpen") then return end
 if action == "FallPath" then
  if dying then
   fallPath = duration
   local params = RaycastParams.new()
   params.FilterType = Enum.RaycastFilterType.Exclude
   local model = targets.Get(player)
   params.FilterDescendantsInstances = model and {character,model} or {character}
   local floor = workspace:Raycast(fallFrom.Position+Vector3.new(0,1,0),Vector3.new(0,-1000,0),params)
   fallFloorY = floor and floor.Position.Y or fallFrom.Position.Y-4
   fallLanding = Vector3.new(fallFrom.Position.X,fallFloorY+0.28,fallFrom.Position.Z)
   fallPath.forward = fallForward
  end
  return
 end
 if action == "Blackout" then
  if dying then TweenService:Create(blackout,TweenInfo.new(0.45,Enum.EasingStyle.Sine),{BackgroundTransparency=0}):Play() end
  return
 end
 if action ~= "Collapse" or dying then return end
 dying = true
 suppressDeathAudio()
 previousRaw = nil
 modeFrom = nil
 fallStart = os.clock()+0.2
 fallPath = nil
 fallDuration = duration or 1.4
 fallFrom = workspace.CurrentCamera.CFrame
 local root = character and character:FindFirstChild("HumanoidRootPart")
 local forward = fallFrom.LookVector
 fallForward = Vector3.new(forward.X,0,forward.Z)
 fallForward = fallForward.Magnitude > 0.01 and fallForward.Unit or Vector3.new(0,0,-1)
 local collapseCharacter = character
 task.spawn(function()
  if encounterSound.SoundId ~= "" and not audioFinished then
   local loadDeadline = os.clock()+8
   while dying and character == collapseCharacter and not encounterSound.IsLoaded and os.clock() < loadDeadline do task.wait(0.05) end
   if encounterSound.IsLoaded and dying and character == collapseCharacter then
    if not encounterSound.IsPlaying and not audioFinished then encounterSound:Play() end
    local remaining = math.max(0,encounterSound.TimeLength-encounterSound.TimePosition)/math.max(encounterSound.PlaybackSpeed,0.1)
    local deadline = os.clock()+remaining+3
    while dying and character == collapseCharacter and not audioFinished and os.clock() < deadline do task.wait(0.05) end
   end
  end
  if dying and character == collapseCharacter then remote:FireServer("AudioFinished") end
 end)
 ContextActionService:BindActionAtPriority("SlendrinaCollapse",function()
  return Enum.ContextActionResult.Sink
 end,false,5000,Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,Enum.PlayerActions.CharacterJump)
 local chairGui = player.PlayerGui:FindFirstChild("ChairControls")
 if chairGui then chairGui.Enabled = false end
 local camera = workspace.CurrentCamera
 camera.CameraType = Enum.CameraType.Scriptable
 blackout.BackgroundTransparency = 1
 TweenService:Create(blur,TweenInfo.new(0.6,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{Size=5}):Play()
end)
RunService:BindToRenderStep("SlendrinaStare",Enum.RenderPriority.Camera.Value+3,function(dt) local frameMouseMotion=mouseMotion
 mouseMotion=Vector2.zero
 local camera = workspace.CurrentCamera
 if player:GetAttribute("GameStarted") ~= true or player:GetAttribute("SettingsOpen") or player:GetAttribute("MenuTransition") then stareFrame.Update(0,0,false) return end
 syncAppearances()
 viewTime+=dt
 if not committed and not dying and camera.CameraType==Enum.CameraType.Custom and viewTime>=0.2 and humanoid and humanoid.Health>0 then
  viewTime=0
  local viewport=camera.ViewportSize
  remote:FireServer("View",camera.CFrame,camera.FieldOfView,viewport.X/math.max(viewport.Y,1))
 end
 blur.Parent = camera
 color.Parent = camera
 if committed or dying then
  UserInputService.MouseBehavior=Enum.MouseBehavior.LockCenter
  hideAvatar()
  local stick=lookStick.Magnitude>0.15 and lookStick.Unit*((lookStick.Magnitude-0.15)/0.85) or Vector2.zero
  local input=frameMouseMotion
  if committed and not dying and os.clock()-acquireCameraTime>0.2 and not escapeRequested then
   local extra=touchMotion*1.2+stick*300*dt
   local kx=((UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right)) and 1 or 0)-((UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left)) and 1 or 0)
   local ky=((UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down)) and 1 or 0)-((UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up)) and 1 or 0)
   extra+=Vector2.new(kx,ky)*240*dt
   if extra.Magnitude>0 then resistance.AddInput(dragState,extra) end
  end
  touchMotion=Vector2.zero
  if committed and not dying and os.clock()-acquireCameraTime>0.2 and not escapeRequested then
   local released
   dragOffset,released=resistance.Step(dragState,input,dt)
   player:SetAttribute("SlendrinaEscapeProgress",math.clamp(dragState.drag/resistance.RequiredDistance,0,1))
   if released then
			escapeRequested=true
			player:SetAttribute("EscapeSentAt",os.clock())
			remote:FireServer("Escape",dragState.direction,dragState.drag)
		elseif escapeRequested then
			-- if the server never acknowledges, let the player keep struggling
			-- rather than being held forever with the camera locked
			local sent=player:GetAttribute("EscapeSentAt")
			if sent and os.clock()-sent>1.5 then escapeRequested=false dragState.drag=0 end
		end
  end
  camera.CameraType = Enum.CameraType.Scriptable
  if dying then
   stareFrame.Update(1,0,false)
   noise.Visible=false
   if fallPath and fallFrom then
    local elapsed = workspace:GetServerTimeNow()-fallPath.startTime
    local _,rebound,contact = motion.Sample(fallPath.from,fallPath.finish,elapsed,fallPath.duration,fallPath.settleDuration)
    local t = math.clamp(elapsed/fallPath.duration,0,1)
    local rotation = t*t*(3-2*t)
    local landing = fallLanding or Vector3.new(fallFrom.Position.X,fallPath.floorY+0.28,fallFrom.Position.Z)
    local position = fallFrom.Position:Lerp(landing,t*t)+Vector3.new(0,rebound,0)
    position = Vector3.new(position.X,math.max(position.Y,(fallFloorY or fallPath.floorY)+0.18),position.Z)
    local desired = CFrame.lookAt(position,position+fallPath.forward*3-Vector3.new(0,1.6,0))*CFrame.Angles(0,0,math.rad(65))
    local impactTime = math.max(0,elapsed-fallPath.duration)
    local jolt = contact and math.sin(impactTime*42)*math.exp(-impactTime*13)*0.025 or 0
    camera.CFrame = CFrame.new(position)*fallFrom.Rotation:Lerp(desired.Rotation,rotation)*CFrame.Angles(jolt,0,-jolt*0.5)
   end
   return
  end
  local model = targets.Get(player)
  local face = model and model:FindFirstChild("Head")
  if face and acquireCameraFrom then
   local elapsed = os.clock()-acquireCameraTime
   local origin = acquireCameraFrom.Position
   local direction = face.Position-origin
   if direction.Magnitude > 0.01 then
    local target = CFrame.lookAt(origin,face.Position)
    local angle = math.acos(math.clamp(acquireCameraFrom.LookVector:Dot(direction.Unit),-1,1))
    local fraction = 1
    local t = math.clamp(elapsed/0.65,0,1)
    local rotation = acquireCameraFrom.Rotation:Lerp(target.Rotation,fraction*t*t*(3-2*t))
    local strength=math.rad(0.2+0.65*math.clamp(exposure/stareDuration,0,1))*math.clamp(elapsed/0.35,0,1)
    local shake=CFrame.Angles(math.noise(elapsed*19,0,0)*strength,math.noise(0,elapsed*23,0)*strength,math.noise(0,0,elapsed*17)*strength*0.6)
    camera.CFrame = CFrame.new(origin)*rotation*CFrame.Angles(dragOffset.Y,dragOffset.X,0)*shake
   end
   camera.FieldOfView = controlSnapshot.fov
  end
  exposure = math.min(exposure+dt,stareDuration)
  local intensity = exposure/stareDuration
  stareFrame.Update(math.max(0.08,intensity),0,false)
  blur.Size = intensity*setting("MaxBlur",22)
  color.Saturation = -0.8*intensity
  color.Contrast = intensity*0.3
  encounterSound.Volume = package.EncounterSound.Volume*(0.3+0.7*intensity)
  noise.Visible=false
  return
 end
 blur.Size = 0
 color.Saturation = 0
 color.Contrast = 0
 noise.Visible = false
 stareFrame.Update(0,0,false)
 local blocked = not humanoid or humanoid.Health <= 0 or humanoid.Sit or humanoid.SeatPart or camera.CameraType ~= Enum.CameraType.Custom or player:GetAttribute("ChairCameraPhase") == "Moving" or player:GetAttribute("ChairTransition") or package:GetAttribute("Enabled") == false
 sampleTime += dt
 if not blocked and sampleTime >= 0.1 then
  sampleTime = 0
  local raw = camera.CFrame
  local target = gaze.Find(raw.Position,raw.LookVector,character,setting("StareAngle",22),camera,targets.Get(player))
  if target then remote:FireServer("Gaze",raw.Position,raw.LookVector) end
 end
 if returnCameraFrom then
  returnElapsed+=dt
  local t=math.clamp(returnElapsed/0.4,0,1)
  camera.CFrame=returnCameraFrom:Lerp(camera.CFrame,t*t*(3-2*t))
  if t>=1 then returnCameraFrom=nil end
 end
end)
player.CharacterRemoving:Connect(function()
 pendingRespawnFade=committed or dying
 releaseSequence()
 if pendingRespawnFade then blackout.BackgroundTransparency=0 end
end)
player:SetAttribute("SlendrinaControllerReady",true)
