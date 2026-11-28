local CollectionService=game:GetService("CollectionService")
local TweenService=game:GetService("TweenService")
local registry={}
local function register(drawer)
 if registry[drawer] or not drawer:IsDescendantOf(workspace) then return end
 local prompt=drawer:FindFirstChild("DrawerPrompt",true)
 if not prompt then return end
 local closed=drawer:GetPivot()
 local offset=drawer:GetAttribute("DrawerOpenOffset") or Vector3.new(0,0,-3)
 local opened=closed*CFrame.new(offset)
 local state={busy=false,open=false}
 registry[drawer]=state
 drawer:SetAttribute("DrawerOpen",false)
 prompt.ActionText="Open"
 prompt.Triggered:Connect(function(player)
  if state.busy or not prompt.Enabled or not drawer:IsDescendantOf(workspace) then return end
  if (player:GetAttribute("GameStarted")~=true or player:GetAttribute("GamePaused")) or player:GetAttribute("ChairTransition") or player:GetAttribute("SlendrinaActive") or player:GetAttribute("SlendrinaLocked") or player:GetAttribute("SlendrinaDying") then return end
  local char=player.Character
  local hum=char and char:FindFirstChildOfClass("Humanoid")
  local root=char and char:FindFirstChild("HumanoidRootPart")
  local anchor=prompt.Parent
  local position=anchor:IsA("Attachment") and anchor.WorldPosition or anchor.Position
  if not root or not hum or hum.Health<=0 or hum.Sit or (root.Position-position).Magnitude>prompt.MaxActivationDistance then return end
  local params=RaycastParams.new()
  params.FilterType=Enum.RaycastFilterType.Exclude
  params.FilterDescendantsInstances={char,drawer}
  params.RespectCanCollide=true
  local head=char:FindFirstChild("Head") or root
  if workspace:Raycast(head.Position,position-head.Position,params) then return end
  state.busy=true
  prompt.Enabled=false
  local value=Instance.new("CFrameValue")
  value.Value=drawer:GetPivot()
  local connection=value.Changed:Connect(function(cf)
   if drawer:IsDescendantOf(workspace) then drawer:PivotTo(cf) end
  end)
  local destination=state.open and closed or opened
  local tween=TweenService:Create(value,TweenInfo.new(0.65,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),{Value=destination})
  tween:Play()
  tween.Completed:Wait()
  connection:Disconnect()
  value:Destroy()
  if drawer:IsDescendantOf(workspace) then
   drawer:PivotTo(destination)
   state.open=not state.open
   drawer:SetAttribute("DrawerOpen",state.open)
   prompt.ActionText=state.open and "Close" or "Open"
   prompt.Enabled=true
  end
  state.busy=false
 end)
end
for _,drawer in CollectionService:GetTagged("InteractionDrawer") do register(drawer) end
CollectionService:GetInstanceAddedSignal("InteractionDrawer"):Connect(register)
CollectionService:GetInstanceRemovedSignal("InteractionDrawer"):Connect(function(drawer) registry[drawer]=nil end)
