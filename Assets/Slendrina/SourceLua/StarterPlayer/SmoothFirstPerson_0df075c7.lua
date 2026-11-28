local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local cameraPreference=require(ReplicatedStorage:WaitForChild("SlendrinaEncounter"):WaitForChild("SessionCamera"))
local player = Players.LocalPlayer
UserInputService.MouseDeltaSensitivity = 0.5
local remote = ReplicatedStorage:WaitForChild("ChairStandUp")
local humanoid
local character
local viewmodel
local viewRoot
local viewParts = {}
local targets = {}
local connections = {}
local phase = 0
local sway = Vector2.zero
local function disableJump()
	if humanoid then
		humanoid.Jump = false
		humanoid.JumpPower = 0
		humanoid.JumpHeight = 0
		humanoid.AutoJumpEnabled = false
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	end
	return Enum.ContextActionResult.Sink
end
ContextActionService:BindActionAtPriority("ChairNoJump",disableJump,false,3000,Enum.PlayerActions.CharacterJump)
UserInputService.JumpRequest:Connect(disableJump)
local function stand(_, state)
	if player:GetAttribute("GameStarted")==true and not player:GetAttribute("SettingsOpen") and not player:GetAttribute("GamePaused") and state == Enum.UserInputState.Begin and humanoid and humanoid.SeatPart and humanoid.SeatPart:GetAttribute("HoldChair") and not player:GetAttribute("ChairTransition") and player:GetAttribute("ChairCameraPhase") ~= "Moving" and not player:GetAttribute("SlendrinaLocked") and not player:GetAttribute("SlendrinaDying") then remote:FireServer() end
	disableJump()
	return Enum.ContextActionResult.Sink
end
local function seatChanged()
	if player:GetAttribute("SlendrinaDying") or player:GetAttribute("SlendrinaLocked") then return end
	if player:GetAttribute("SlendrinaActive") then return end
	local seat = humanoid and humanoid.SeatPart
	cameraPreference.Apply()
	if seat and seat:GetAttribute("HoldChair") then
		ContextActionService:BindActionAtPriority("ChairStand",stand,false,3500,Enum.KeyCode.Space)
	else
		ContextActionService:UnbindAction("ChairStand")
	end
	local gui = player.PlayerGui:FindFirstChild("ChairControls")
	if gui then gui.Enabled = false end
end
player:GetAttributeChangedSignal("SlendrinaActive"):Connect(seatChanged)
player:GetAttributeChangedSignal("SlendrinaLocked"):Connect(seatChanged)
local function setup(newCharacter)
	for _,connection in ipairs(connections) do connection:Disconnect() end
	table.clear(connections)
	local previousViewmodel=viewmodel
	viewmodel=nil viewRoot=nil humanoid=nil
	if previousViewmodel then previousViewmodel:Destroy() end
	table.clear(viewParts)
	table.clear(targets)
	character = newCharacter
	humanoid = character:WaitForChild("Humanoid")
	character:WaitForChild("HumanoidRootPart")
	if player.Character~=newCharacter then return end
	cameraPreference.Apply()
	disableJump()
	table.insert(connections,humanoid:GetPropertyChangedSignal("SeatPart"):Connect(seatChanged))
	seatChanged()
	local original = character.Archivable
	character.Archivable = true
	viewmodel = character:Clone()
	character.Archivable = original
	viewmodel.Name = "FirstPersonArms"
	for _,item in viewmodel:GetDescendants() do
		if item:IsA("LuaSourceContainer") or item:IsA("Accessory") or item:IsA("Tool") or item:IsA("Sound") or item:IsA("Decal") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
			item.Massless = true
			item.CastShadow = false
			local arm = item.Name:find("Arm") or item.Name:find("Hand")
			item.Transparency = arm and 0 or 1
			item.LocalTransparencyModifier = 0
			if arm then table.insert(viewParts,item) end
		end
	end
	viewRoot = viewmodel:FindFirstChild("HumanoidRootPart")
	viewRoot.Anchored = true
	local clonedHumanoid = viewmodel:FindFirstChildOfClass("Humanoid")
	if clonedHumanoid then clonedHumanoid:Destroy() end
	local vh = Instance.new("AnimationController")
	vh.Name = "ArmAnimationController"
	vh.Parent = viewmodel
	Instance.new("Animator",vh)
	viewmodel.PrimaryPart = viewRoot
	viewmodel.Parent = workspace.CurrentCamera
	for _,side in ipairs({"Left","Right"}) do
		local upper = viewmodel:FindFirstChild(side .. "UpperArm")
		local hand = viewmodel:FindFirstChild(side .. "Hand")
		if upper and hand then
			local target = Instance.new("Attachment")
			target.Name = side .. "HandTarget"
			target.Parent = viewRoot
			local ik = Instance.new("IKControl")
			ik.Name = side .. "ArmIK"
			ik.Type = Enum.IKControlType.Position
			ik.ChainRoot = upper
			ik.EndEffector = hand
			ik.Target = target
			ik.SmoothTime = 0.05
			ik.Weight = 1
			ik.Parent = vh
			targets[side] = target
		else
			local torso = viewmodel:FindFirstChild("Torso")
			local shoulder = torso and torso:FindFirstChild(side .. " Shoulder")
			if shoulder then shoulder.C0 = shoulder.C0 * CFrame.Angles(math.rad(-25),0,0) end
		end
	end
	-- hand targets never change, so set them once instead of every frame
	for side,target in pairs(targets) do
		local sign = side == "Left" and -1 or 1
		target.Position = Vector3.new(sign*0.85,-0.45,-1.45)
	end
	sway = Vector2.zero
end
player.CharacterAdded:Connect(setup)
if player.Character then task.spawn(setup,player.Character) end
local cinematic = false
local cameraTween
local cameraBefore
local seatTrack
local function releaseCamera()
	if not cinematic then return end
	cinematic = false
	player:SetAttribute("ChairCameraPhase","Ready")
	if cameraTween then cameraTween:Cancel() cameraTween = nil end
	if seatTrack then seatTrack:Stop(0.2) seatTrack = nil end
	ContextActionService:UnbindAction("ChairTransitionLock")
	local camera = workspace.CurrentCamera
	if player:GetAttribute("SlendrinaDying") or player:GetAttribute("SlendrinaLocked") then return end
	if humanoid then camera.CameraSubject = humanoid end
	if player:GetAttribute("GameStarted")==true and not player:GetAttribute("SettingsOpen") then camera.CameraType = Enum.CameraType.Custom end
	seatChanged()
end
remote.OnClientEvent:Connect(function(action,target,duration,kind)
	if action == "Begin" then
		if player:GetAttribute("GameStarted")~=true or player:GetAttribute("SettingsOpen") then return end
		if cameraTween then cameraTween:Cancel() end
		if seatTrack then seatTrack:Stop(0.2) seatTrack = nil end
		cinematic = true
		player:SetAttribute("ChairCameraPhase","Moving")
		if kind == "Sit" and character and humanoid then
			local animate = character:FindFirstChild("Animate")
			local sit = animate and animate:FindFirstChild("sit")
			local animation = sit and sit:FindFirstChildWhichIsA("Animation",true)
			local animator = humanoid:FindFirstChildOfClass("Animator")
			if animation and animator then
				local ok,track = pcall(function() return animator:LoadAnimation(animation) end)
				if ok then seatTrack = track seatTrack.Priority = Enum.AnimationPriority.Action seatTrack:Play(0.6) end
			end
		end
		cameraBefore = workspace.CurrentCamera.CFrame
		if humanoid then humanoid:Move(Vector3.zero) end
		ContextActionService:BindActionAtPriority("ChairTransitionLock",function()
			return Enum.ContextActionResult.Sink
		end,false,4000,Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,Enum.PlayerActions.CharacterJump)
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = cameraBefore
		cameraTween = game:GetService("TweenService"):Create(camera,TweenInfo.new(typeof(duration)=="number" and duration or 0.6,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{CFrame=target})
		cameraTween:Play()
	elseif action == "Finish" or action == "Cancel" then
		releaseCamera()
	end
end)
player.CharacterRemoving:Connect(releaseCamera)
player:GetAttributeChangedSignal("SettingsOpen"):Connect(function() if player:GetAttribute("SettingsOpen") then releaseCamera() end end)
player:GetAttributeChangedSignal("GameStarted"):Connect(function() if player:GetAttribute("GameStarted")~=true then releaseCamera() end end)
-- Camera + 2: after the default camera (Camera) and the eye offset in
-- FirstPersonBody (Camera + 1), so the arms sit on the real eye.
RunService:BindToRenderStep("ChairFirstPerson",Enum.RenderPriority.Camera.Value+2,function(dt)
	local camera = workspace.CurrentCamera
	if not humanoid or not character or not viewmodel or not viewRoot then return end
	local seat = humanoid.SeatPart
	local seated = seat ~= nil and seat:GetAttribute("HoldChair") == true
	local visible = player:GetAttribute("GameStarted")==true and not player:GetAttribute("SettingsOpen") and (seated or player:GetAttribute("PreferredCameraView")~="Third") and not player:GetAttribute("SlendrinaLocked") and humanoid.Health > 0 and camera.CameraType == Enum.CameraType.Custom
	for _,part in ipairs(viewParts) do part.LocalTransparencyModifier = visible and 0 or 1 end
	if not visible then
		viewmodel.Parent = nil
		sway = Vector2.zero
		return
	end
	viewmodel.Parent = camera
	phase += dt * 1.8
	local delta = UserInputService:GetMouseDelta()
	sway = sway:Lerp(Vector2.new(math.clamp(delta.X,-18,18),math.clamp(delta.Y,-18,18)),1-math.exp(-12*dt))
	-- arms are locked to the eye; only the small sway is smoothed, so they never
	-- trail behind the camera when turning
	viewmodel:PivotTo(camera.CFrame * CFrame.new(0,-1.65,1.2) * CFrame.Angles(-sway.Y*0.0015,-sway.X*0.0015,math.sin(phase)*0.002))
end)

player:SetAttribute("ChairControllerReady",true)
