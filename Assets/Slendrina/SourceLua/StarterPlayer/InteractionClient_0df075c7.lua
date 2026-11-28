local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PPS = game:GetService("ProximityPromptService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer
local ink = Color3.fromRGB(242,235,214)
local records, outlines = {}, {}
local selected, inputPrompt, holding, inputType, inputPress
local gui = Instance.new("ScreenGui")
gui.Name = "SketchInteractions"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 8
gui.Parent = player:WaitForChild("PlayerGui")
local group = Instance.new("CanvasGroup")
group.Name = "HandPrompt"
group.AnchorPoint = Vector2.new(0.5,0.5)
group.Position = UDim2.fromScale(0.5,0.59)
group.Size = UDim2.fromOffset(180,145)
group.BackgroundTransparency = 1
group.GroupTransparency = 1
group.Parent = gui
local button = Instance.new("TextButton")
button.Name = "Interact"
button.Text = ""
button.BackgroundTransparency = 1
button.Size = UDim2.fromScale(1,1)
button.Parent = group
local hand = Instance.new("Frame")
hand.Name = "SketchedHand"
hand.BackgroundTransparency = 1
hand.Position = UDim2.fromOffset(49,4)
hand.Size = UDim2.fromOffset(82,94)
hand.Parent = button
local function stroke(a,b,width,alpha)
 a={82-a[1],a[2]}
 b={82-b[1],b[2]}
 local delta = Vector2.new(b[1]-a[1],b[2]-a[2])
 local line = Instance.new("Frame")
 line.AnchorPoint = Vector2.new(0.5,0.5)
 line.Position = UDim2.fromOffset((a[1]+b[1])/2,(a[2]+b[2])/2)
 line.Size = UDim2.fromOffset(delta.Magnitude,width)
 line.Rotation = math.deg(math.atan2(delta.Y,delta.X))
 line.BorderSizePixel = 0
 line.BackgroundColor3 = ink
 line.BackgroundTransparency = alpha or 0
 line.Parent = hand
 local round = Instance.new("UICorner")
 round.CornerRadius = UDim.new(1,0)
 round.Parent = line
end
local paths = {
 {{30,88},{29,77},{23,69},{18,61},{8,48},{7,43},{10,40},{14,41},{25,52},{27,52},{23,27},{22,17},{24,13},{28,13},{31,17},{35,40},{36,39},{35,10},{37,5},{41,4},{44,7},{46,37},{48,37},{49,14},{52,10},{56,11},{58,15},{58,42},{61,43},{63,25},{66,22},{70,23},{72,27},{71,49},{69,64},{64,75},{62,88}},
 {{29,77},{38,75},{48,77},{62,77}},
 {{28,53},{35,55},{41,64}},
 {{36,48},{46,45},{57,48}},
 {{36,67},{45,62},{57,63}},
 {{26,28},{30,27}},{{38,22},{43,21}},{{51,29},{56,29}},{{65,38},{69,38}},
 {{34,82},{33,89}},{{57,81},{58,89}},
}
for p,path in paths do
 for i=1,#path-1 do
  stroke(path[i],path[i+1],p==1 and 1.65 or 1.05,p==1 and 0.05 or 0.35)
  if p==1 and i%3~=0 then
   stroke({path[i][1]+1.5,path[i][2]-0.8},{path[i+1][1]+1,path[i+1][2]+0.6},0.7,0.64)
  end
 end
end
local caption = Instance.new("TextLabel")
caption.Name = "Action"
caption.BackgroundTransparency = 1
caption.Position = UDim2.fromOffset(0,103)
caption.Size = UDim2.fromOffset(180,25)
caption.TextColor3 = ink
caption.TextStrokeTransparency = 0.45
caption.TextSize = 18
caption.Font = Enum.Font.SpecialElite
caption.Parent = button
local itemIcon = Instance.new("ImageLabel")
itemIcon.Name = "ItemIcon"
itemIcon.BackgroundTransparency = 1
itemIcon.Position = UDim2.fromOffset(54,8)
itemIcon.Size = UDim2.fromOffset(72,72)
itemIcon.ScaleType = Enum.ScaleType.Fit
itemIcon.Visible = false
itemIcon.Parent = button
local itemName = Instance.new("TextLabel")
itemName.Name = "ItemName"
itemName.BackgroundTransparency = 1
itemName.Position = UDim2.fromOffset(0,82)
itemName.Size = UDim2.fromOffset(180,20)
itemName.TextColor3 = ink
itemName.TextTransparency = 0.25
itemName.TextStrokeTransparency = 0.5
itemName.TextSize = 15
itemName.Font = Enum.Font.SpecialElite
itemName.Visible = false
itemName.Parent = button
local track = Instance.new("Frame")
track.Position = UDim2.fromOffset(52,134)
track.Size = UDim2.fromOffset(76,2)
track.BorderSizePixel = 0
track.BackgroundColor3 = ink
track.BackgroundTransparency = 0.8
track.Parent = group
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(0,1)
fill.BorderSizePixel = 0
fill.BackgroundColor3 = ink
fill.Parent = track
local function blocked()
 local char = player.Character
 local hum = char and char:FindFirstChildOfClass("Humanoid")
 return not hum or hum.Health<=0 or hum.Sit or (player:GetAttribute("GameStarted")~=true or player:GetAttribute("SettingsOpen") or player:GetAttribute("GamePaused"))
  or player:GetAttribute("ChairTransition") or player:GetAttribute("ChairCameraPhase")=="Moving"
  or player:GetAttribute("SlendrinaActive") or player:GetAttribute("SlendrinaLocked")
  or player:GetAttribute("SlendrinaDying") or GuiService.MenuIsOpen or UIS:GetFocusedTextBox()~=nil
end
local function getPart(prompt)
 local parent = prompt.Parent
 if parent and parent:IsA("Attachment") then return parent.Parent,parent.WorldPosition end
 if parent and parent:IsA("BasePart") then return parent,parent.Position end
 if parent and parent:IsA("Model") then return parent.PrimaryPart,parent:GetPivot().Position end
end
local function register(prompt)
 if not prompt:IsA("ProximityPrompt") or not prompt:GetAttribute("SketchInteraction") or records[prompt] then return end
 local reference = prompt:FindFirstChild("InteractionTarget")
 local target = reference and reference.Value
 if not target then return end
 local outline = outlines[target]
 if not outline then
  local h = Instance.new("Highlight")
  h.Name = "InteractionOutline"
  h.Adornee = target
  h.FillTransparency = 1
  h.OutlineColor = Color3.new(1,1,1)
  h.OutlineTransparency = 1
  h.DepthMode = Enum.HighlightDepthMode.Occluded
  h.Enabled = false
  h.Parent = gui
  outline = {highlight=h,alpha=0,wanted=0}
  outlines[target] = outline
 end
 records[prompt] = {target=target,outline=outline,shown=false,alpha=0}
end
for _,v in workspace:GetDescendants() do register(v) end
workspace.DescendantAdded:Connect(function(v)
 if v:IsA("ProximityPrompt") then task.defer(register,v) end
end)
PPS.PromptShown:Connect(function(prompt,kind)
 register(prompt)
 if records[prompt] then records[prompt].shown=true selected=prompt inputType=kind end
end)
PPS.PromptHidden:Connect(function(prompt)
 if records[prompt] then records[prompt].shown=false end
 if selected==prompt then selected=nil holding=nil end
 if inputPrompt==prompt then prompt:InputHoldEnd() inputPrompt=nil end
end)
PPS.PromptButtonHoldBegan:Connect(function(prompt)
 if prompt==selected then holding=os.clock() end
end)
PPS.PromptButtonHoldEnded:Connect(function(prompt)
 if prompt==selected then holding=nil end
end)
local function release()
 if inputPrompt then inputPrompt:InputHoldEnd() inputPrompt=nil end
 inputPress=nil
end
local function touchStandAvailable()
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 return player:GetAttribute("GameStarted")==true and not player:GetAttribute("SettingsOpen") and not player:GetAttribute("GamePaused") and UIS.TouchEnabled and hum and hum.Health>0 and hum.SeatPart and hum.SeatPart:GetAttribute("HoldChair")
  and not player:GetAttribute("ChairTransition") and player:GetAttribute("ChairCameraPhase")~="Moving"
  and not player:GetAttribute("SlendrinaActive") and not player:GetAttribute("SlendrinaLocked")
  and not player:GetAttribute("SlendrinaDying") and not GuiService.MenuIsOpen
end
button.InputBegan:Connect(function(input)
 if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
 if touchStandAvailable() then
  game:GetService("ReplicatedStorage"):WaitForChild("ChairStandUp"):FireServer()
 elseif selected and not blocked() and not inputPress then
  inputPress=input inputPrompt=selected inputPrompt:InputHoldBegin()
 end
end)
UIS.InputEnded:Connect(function(input)
 if input==inputPress then release() end
end)
UIS.WindowFocusReleased:Connect(release)
local uiAlpha=0
RunService.RenderStepped:Connect(function(dt)
 local isBlocked=blocked()
 local camera=workspace.CurrentCamera
 local char=player.Character
 local root=char and char:FindFirstChild("HumanoidRootPart")
 local smoothing=1-math.exp(-dt/0.16)
 for _,o in outlines do o.wanted=0 end
 for prompt,r in records do
  if not prompt:IsDescendantOf(workspace) or not r.target:IsDescendantOf(workspace) then
   records[prompt]=nil
  else
   local part,position=getPart(prompt)
   local wanted=0
   if not isBlocked and prompt.Enabled and root and camera and part then
    local distance=(root.Position-position).Magnitude
    local range=prompt.MaxActivationDistance
    if distance<range then
     local params=RaycastParams.new()
     params.FilterType=Enum.RaycastFilterType.Exclude
     params.FilterDescendantsInstances={char,camera,r.target,part}
     params.RespectCanCollide=true
     if not workspace:Raycast(camera.CFrame.Position,position-camera.CFrame.Position,params) then
      wanted=math.clamp((range-distance)/3,0,1)
     end
    end
   end
   r.alpha=wanted
   r.outline.wanted=math.max(r.outline.wanted,wanted)
  end
 end
 for target,o in outlines do
  o.alpha+=(o.wanted-o.alpha)*smoothing
  if math.abs(o.wanted-o.alpha)<0.001 then o.alpha=o.wanted end
  o.highlight.OutlineTransparency=(1-o.alpha)^1.12
  o.highlight.Enabled=o.alpha>0.005
  if not target:IsDescendantOf(workspace) then o.highlight:Destroy() outlines[target]=nil end
 end
 local r=selected and records[selected]
 local visible=r and r.shown and selected.Enabled and not isBlocked
 local touchStand=touchStandAvailable()
 local wanted=touchStand and 1 or visible and math.max(0.25,r.alpha) or 0
 uiAlpha+=(wanted-uiAlpha)*smoothing
 group.GroupTransparency=1-uiAlpha
 group.Visible=uiAlpha>0.005
 button.Active=visible==true or touchStand==true
 if isBlocked then release() holding=nil end
 if touchStand then
  caption.Text="Tap to stand"
  hand.Visible=true itemIcon.Visible=false itemName.Visible=false
  track.Visible=false
  hand.Rotation=0
 elseif visible then
  local key=inputType==Enum.ProximityPromptInputType.Touch and "" or inputType==Enum.ProximityPromptInputType.Gamepad and "[X]  " or "[E]  "
  local icon=selected:GetAttribute("PickupIcon")
  local isPickup=type(icon)=="string" and icon~=""
  itemIcon.Visible=isPickup itemName.Visible=isPickup hand.Visible=not isPickup
  if isPickup then itemIcon.Image=icon itemIcon.Rotation=math.sin(os.clock()*2.2)*5 itemName.Text=selected.ObjectText end
  caption.Text=key..(selected.HoldDuration>0 and "Hold to " or "")..selected.ActionText
  track.Visible=selected.HoldDuration>0
  local progress=holding and math.clamp((os.clock()-holding)/math.max(selected.HoldDuration,0.001),0,1) or 0
  fill.Size=UDim2.fromScale(progress,1)
  hand.Rotation=holding and 3*progress or 0
 end
end)
player:SetAttribute("SketchInteractionsReady",true)
