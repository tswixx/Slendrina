local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local StarterGui=game:GetService("StarterGui")
local player=Players.LocalPlayer
local package=game:GetService("ReplicatedStorage"):WaitForChild("SurvivalUI")
local action=package:WaitForChild("Action")
local inventory=player:WaitForChild("SurvivalInventory")
local FX=require(package:WaitForChild("Presentation"))
local Native=require(package:WaitForChild("NativeUI"))
local function make(class,parent,props)
 local item=Instance.new(class)
 for k,v in props do item[k]=v end
 item.Parent=parent
 return item
end
local white=Color3.fromRGB(236,231,217)
local gui=make("ScreenGui",player:WaitForChild("PlayerGui"),{Name="SurvivalHUD",ResetOnSpawn=false,DisplayOrder=20,IgnoreGuiInset=false,Enabled=false})
local cluster=make("CanvasGroup",gui,{Name="StatusCluster",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,12),Size=UDim2.fromOffset(320,350),BackgroundTransparency=1})
local scale=make("UIScale",cluster,{Scale=1})
local function art(parent,name,asset,x,y,w,h,button,color)
 return Native.Icon(parent,name,asset,x,y,w,h,button,color)
end
local function text(parent,name,value,x,y,w,h,size,color)
 return make("TextLabel",parent,{Name=name,Text=value,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,TextColor3=color or white,TextSize=size,Font=Enum.Font.Antique,TextStrokeTransparency=0.35})
end
local clock=art(cluster,"RoundClock","Clock",98,0,214,214)
local handPivot=make("Frame",clock,{Name="CountdownHand",Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
make("ImageLabel",handPivot,{Name="Hand",AnchorPoint=Vector2.new(0.5,440/512),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(17,90),BackgroundTransparency=1,Image="rbxassetid://131497099088900",ScaleType=Enum.ScaleType.Stretch})
local hub=make("Frame",clock,{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(8,8),BackgroundTransparency=1,BorderSizePixel=0,BackgroundColor3=Color3.fromRGB(52,64,59)})
make("UICorner",hub,{CornerRadius=UDim.new(1,0)})
local function meter(name,asset,x,y,color,button)
 local holder=make("Frame",cluster,{Name=name,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(78,78),BackgroundTransparency=1})
 local base=art(holder,"Outline",asset,0,0,78,78,false,color)
 local filled=make("CanvasGroup",holder,{Name="Filled",Size=UDim2.fromOffset(78,78),BackgroundTransparency=1,ZIndex=1})
 local segs={} local N=72
 for i=1,N do
  local arm=make("Frame",filled,{Name="Seg",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset(39,39),Size=UDim2.fromOffset(4,56),Rotation=(i-0.5)/N*360,BackgroundTransparency=1,ZIndex=1})
  make("Frame",arm,{Name="Bar",Size=UDim2.new(1,0,0,13),BackgroundColor3=color,BackgroundTransparency=0,BorderSizePixel=0,ZIndex=1})
  segs[i]=arm
 end
 base.ZIndex=3
 for _,d in base:GetDescendants() do if d:IsA("GuiObject") then d.ZIndex=4 end end
 local core=make("Frame",holder,{Name="Core",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(32,32),BackgroundColor3=Color3.fromRGB(8,8,10),BorderSizePixel=0,ZIndex=2})
 make("UICorner",core,{CornerRadius=UDim.new(1,0)})
 local level=make("NumberValue",holder,{Name="Level",Value=1})
 local lastShown=N
	local function sweep(v)
  local n=math.clamp(v,0,1)*N
  local shown=math.clamp(math.floor(n+0.5),0,N)
		if shown~=lastShown then
			if shown>lastShown then
				for i=lastShown+1,shown do segs[i].Visible=true end
			else
				for i=shown+1,lastShown do segs[i].Visible=false end
			end
			lastShown=shown
		end
 end
 level.Changed:Connect(sweep) sweep(1)
 local hit=make("ImageButton",holder,{Name="Input",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Image="",AutoButtonColor=false})
 local hover=make("UIScale",holder,{Scale=1})
 hit.MouseEnter:Connect(function() FX.Tween(hover,.28,{Scale=1.045}) end)
 hit.MouseLeave:Connect(function() FX.Tween(hover,.38,{Scale=1}) end)
 return hit,level,filled
end
local heart,healthFill= meter("Health","Health",4,137,Color3.fromRGB(228,37,119))
local keyIcon,keyFill= meter("Keys","Keys",113,210,Color3.fromRGB(255,183,35))

local torch,torchFill,torchArt=meter("Torch","Torch",226,219,Color3.fromRGB(18,226,219),true)
local bag=art(gui,"InventoryButton","Bag",0,0,74,74,true)
bag.AnchorPoint=Vector2.new(0.5,1)
bag.Position=UDim2.new(0.5,0,1,-12)

local panel=make("CanvasGroup",gui,{Name="InventoryPanel",AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-98),Size=UDim2.fromOffset(350,260),BackgroundColor3=Color3.fromRGB(9,10,12),BackgroundTransparency=0.08,BorderSizePixel=0,Visible=false})
make("UIStroke",panel,{Color=white,Thickness=1,Transparency=0.5})
local panelScale=make("UIScale",panel,{Scale=1})
text(panel,"Title","INVENTORY",15,12,320,28,21)
local inventoryText=text(panel,"Items","",20,53,310,182,16)
inventoryText.TextXAlignment=Enum.TextXAlignment.Left
inventoryText.TextYAlignment=Enum.TextYAlignment.Top
inventoryText.TextWrapped=true
local toast=text(gui,"PickupNotice","",0,0,450,36,19)
toast.AnchorPoint=Vector2.new(0.5,0.5)
toast.Position=UDim2.fromScale(0.5,0.76)
local ending=make("CanvasGroup",gui,{Name="RoundEnd",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=0.23,Visible=false,ZIndex=10})
local endTitle=text(ending,"Title","TIME IS UP",0,0,500,60,36)
endTitle.AnchorPoint=Vector2.new(0.5,0.5) endTitle.Position=UDim2.fromScale(0.5,0.4) endTitle.ZIndex=11
local returnButton=make("TextButton",ending,{Name="ReturnToMenu",Text="RETURN TO MENU",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.56),Size=UDim2.fromOffset(245,50),Font=Enum.Font.SpecialElite,TextSize=20,TextColor3=white,BackgroundColor3=Color3.fromRGB(29,25,26),BorderSizePixel=0,ZIndex=11})
make("UIStroke",returnButton,{Color=white,Transparency=0.5})
returnButton.Activated:Connect(function() local event=player.PlayerGui:FindFirstChild("HouseMenuControl") if event then event:Fire("Return") end end)
local function playable()
 return player:GetAttribute("GameStarted")==true and player:GetAttribute("RoundStatus")=="Playing" and not player:GetAttribute("SettingsOpen") and not player:GetAttribute("GamePaused") and not player:GetAttribute("MenuTransition")
end
local function toggleTorch() if playable() then action:FireServer("ToggleTorch") end end
torch.Activated:Connect(toggleTorch)
local bagOpen=false
local bagVersion=0
local function toggleBag()
 if not playable() then return end
 local caseToggle=player.PlayerGui:FindFirstChild("SurvivalCaseToggle")
 if caseToggle then caseToggle:Fire() return end
 bagOpen=not bagOpen bagVersion+=1 local version=bagVersion
 if bagOpen then
  panel.Visible=true panel.GroupTransparency=1 panel.Position=UDim2.new(.5,0,1,-84)
  FX.Tween(panel,.25,{GroupTransparency=0,Position=UDim2.new(.5,0,1,-98)})
 else
  local t=FX.Tween(panel,.18,{GroupTransparency=1,Position=UDim2.new(.5,0,1,-84)})
  task.spawn(function() t.Completed:Wait() if version==bagVersion then panel.Visible=false end end)
 end
end
bag.Input.Activated:Connect(toggleBag)
UIS.InputBegan:Connect(function(input,processed)
 if processed or UIS:GetFocusedTextBox() then return end
 if input.KeyCode==Enum.KeyCode.T or input.KeyCode==Enum.KeyCode.ButtonY then toggleTorch()
 elseif input.KeyCode==Enum.KeyCode.B or input.KeyCode==Enum.KeyCode.DPadUp then toggleBag() end
end)
local function refreshInventory()
 local lines={"Torch  ·  "..math.ceil(player:GetAttribute("TorchPower") or 0).."% power", ""}
 local entries={}
 for _,entry in inventory:GetChildren() do if entry:GetAttribute("PickupKind")=="Key" then table.insert(entries,entry.Value) end end
 table.sort(entries)
 if #entries==0 then table.insert(lines,((player:GetAttribute("KeysCollected") or 0)>0 and "Keys stored in your bag." or "No keys collected.")) else for _,name in entries do table.insert(lines,"•  "..name) end end
 table.insert(lines,"") table.insert(lines,"T / Y  Torch     B / ↑  Bag")
 inventoryText.Text=table.concat(lines,"\n")
end
inventory.ChildAdded:Connect(refreshInventory)
inventory.ChildRemoved:Connect(refreshInventory)
local damageFlash=make("Frame",gui,{Name="DamageFeedback",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(125,8,29),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=0})
local lastHealth
local humanoid
local healthConnection,maxHealthConnection
local function healthChanged()
 local ratio=humanoid and humanoid.MaxHealth>0 and math.clamp(humanoid.Health/humanoid.MaxHealth,0,1) or 0
 healthFill:SetAttribute("Target",ratio)
 if humanoid then
  if lastHealth and humanoid.Health<lastHealth and gui.Enabled then damageFlash.BackgroundTransparency=.9 FX.Tween(damageFlash,.45,{BackgroundTransparency=1}) end
  lastHealth=humanoid.Health
 end

end
local function characterAdded(character)
 if healthConnection then healthConnection:Disconnect() end
 if maxHealthConnection then maxHealthConnection:Disconnect() end
 local hum=character:WaitForChild("Humanoid",10)
 if player.Character~=character then return end
 lastHealth=nil
 humanoid=hum
 if hum then
  healthConnection=hum.HealthChanged:Connect(healthChanged)
  maxHealthConnection=hum:GetPropertyChangedSignal("MaxHealth"):Connect(healthChanged)
 end
 healthChanged()
end
player.CharacterAdded:Connect(characterAdded)
if player.Character then task.spawn(characterAdded,player.Character) end
local lastShown=false
local lastEnded=false
local function refresh()
 local started=player:GetAttribute("GameStarted")==true
 local status=player:GetAttribute("RoundStatus")
 local shown=started and not player:GetAttribute("SettingsOpen") and not player:GetAttribute("MenuTransition")
 gui.Enabled=shown
 if shown and not lastShown then cluster.GroupTransparency=1 FX.Tween(cluster,.45,{GroupTransparency=0}) end
 lastShown=shown
 local ended=false
	if status=="TimeUp" or status=="Defeated" then
		if not ending:GetAttribute("AutoReturn") then
			ending:SetAttribute("AutoReturn",true)
			task.spawn(function()
				local ev=player.PlayerGui:FindFirstChild("HouseMenuControl")
				if ev then ev:Fire("Return") end
			end)
		end
	else
		ending:SetAttribute("AutoReturn",false)
	end
 ending.Visible=started and ended
 if ended and not lastEnded then ending.GroupTransparency=1 FX.Tween(ending,.9,{GroupTransparency=0}) end
 lastEnded=ended
 endTitle.Text="THE HOUSE CLAIMED YOU"
 cluster.Visible=not ended
 bag.Visible=not ended
 if not playable() then bagOpen=false bagVersion+=1 panel.Visible=false end
 local remaining=math.max(0,player:GetAttribute("RoundRemaining") or 0)
 local duration=math.max(1,player:GetAttribute("RoundDuration") or 600)
 local seconds=math.ceil(remaining)
 FX.Tween(handPivot,.2,{Rotation=360*(1-remaining/duration)})
 local power=math.clamp(player:GetAttribute("TorchPower") or 100,0,100)
 torchFill:SetAttribute("Target",power/100)
 FX.Tween(torchArt,.35,{GroupTransparency=player:GetAttribute("TorchOn") and 0 or .18})
 local count=player:GetAttribute("KeysCollected") or 0
 local target=player:GetAttribute("KeysRequired") or 0
 keyFill:SetAttribute("Target",target>0 and math.clamp(count/target,0,1) or (count>0 and 1 or 0))
 refreshInventory()
end
for _,name in {"GameStarted","RoundRemaining","RoundDuration","TorchPower","TorchOn","KeysCollected","KeysRequired","RoundStatus","SettingsOpen","GamePaused","MenuTransition"} do player:GetAttributeChangedSignal(name):Connect(refresh) end
local lamp=make("Part",workspace,{Name="LocalTorchLight",Size=Vector3.new(0.1,0.1,0.1),Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,Transparency=1})
local light=make("SpotLight",lamp,{Name="TorchBeam",Face=Enum.NormalId.Front,Range=55,Angle=68,Brightness=0,Color=Color3.fromRGB(238,241,221),Shadows=true,Enabled=false})
RunService:BindToRenderStep("SurvivalTorch",Enum.RenderPriority.Camera.Value+5,function(dt)
 for _,meter in {healthFill,torchFill,keyFill} do local goal=meter:GetAttribute("Target") or meter.Value meter.Value+=(goal-meter.Value)*(1-math.exp(-12*dt)) end
 local camera=workspace.CurrentCamera
 if camera then lamp.CFrame=camera.CFrame*CFrame.new(0.3,-0.15,-0.6) end
 local on=playable() and player:GetAttribute("TorchOn")==true and humanoid~=nil and humanoid.Health>0
 light.Brightness+=( (on and 2.6 or 0)-light.Brightness)*(1-math.exp(-14*dt))
 light.Enabled=light.Brightness>.015
end)
RunService:BindToRenderStep("SurvivalEndCursor",Enum.RenderPriority.Last.Value+30,function()
 if gui.Enabled and ending.Visible then UIS.MouseBehavior=Enum.MouseBehavior.Default UIS.MouseIconEnabled=true end
end)
local function resize()
 local camera=workspace.CurrentCamera
 if not camera then return end
 local size=camera.ViewportSize
 scale.Scale=math.clamp(math.min(size.X/1280,size.Y/760),0.52,1.15)
 if UIS.TouchEnabled and not UIS.KeyboardEnabled then scale.Scale=math.clamp(math.min(size.X/1600,size.Y/900),0.4,0.8) end
 local bs=bag:FindFirstChild("MobileScale") or Instance.new("UIScale") bs.Name="MobileScale" bs.Parent=bag bs.Scale=scale.Scale
 panelScale.Scale=math.min(1,(size.X-30)/350)
end
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize) end
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health,false) end)
resize() refresh() healthChanged()
