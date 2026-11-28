local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local CAS=game:GetService("ContextActionService")
local SoundService=game:GetService("SoundService")
local player=Players.LocalPlayer
local package=game:GetService("ReplicatedStorage"):WaitForChild("SlendrinaEncounter")
local remote=package:WaitForChild("MenuEvent")
local cameraPreference=require(package:WaitForChild("SessionCamera"))
local playerGui=player:WaitForChild("PlayerGui")
local menuControl=playerGui:WaitForChild("HouseMenuControl")
local cream=Color3.fromRGB(231,223,209)
local muted=Color3.fromRGB(157,152,149)
local red=Color3.fromRGB(155,51,57)
local function make(class,parent,props)
 local item=Instance.new(class)
 for k,v in props do item[k]=v end
 item.Parent=parent
 return item
end
local animations=setmetatable({},{__mode="k"})
local function tween(item,time,props)
 if animations[item] then animations[item]:Cancel() end
 local t=TweenService:Create(item,TweenInfo.new(time,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),props)
 animations[item]=t t:Play() return t
end
if player:GetAttribute("PreferredCameraView")==nil then player:SetAttribute("PreferredCameraView","First") end
if player:GetAttribute("SFXVolume")==nil then player:SetAttribute("SFXVolume",1) end
if player:GetAttribute("MusicVolume")==nil then player:SetAttribute("MusicVolume",1) end
local groups={SFX=SoundService:WaitForChild("SFX"),Music=SoundService:WaitForChild("Music")}
for name,group in groups do group.Volume=player:GetAttribute(name.."Volume") end
local sounds=setmetatable({},{__mode="k"})
local function category(sound)
 local tag=sound:GetAttribute("AudioCategory")
 if tag=="Music" or tag=="SFX" then return tag end
 local group=sound.SoundGroup
 while group and group~=SoundService do
  if group==groups.Music or group.Name=="Music" or group:GetAttribute("AudioCategory")=="Music" then return "Music" end
  group=group.Parent
 end
 return "SFX"
end
local function route(sound)
 if not sound:IsA("Sound") or sounds[sound] then return end
 local connections={}
 sounds[sound]=connections
 local routing=false
 local function apply()
  if routing then return end
  routing=true
  local target=groups[category(sound)]
  local original=sound.SoundGroup
  if original and original~=groups.SFX and original~=groups.Music then
   local top=original
   while top.Parent and top.Parent:IsA("SoundGroup") and top.Parent~=groups.SFX and top.Parent~=groups.Music do top=top.Parent end
   if top.Parent~=target then top.Parent=target end
  elseif original~=target then sound.SoundGroup=target end
  routing=false
 end
 table.insert(connections,sound:GetAttributeChangedSignal("AudioCategory"):Connect(apply))
 table.insert(connections,sound:GetPropertyChangedSignal("SoundGroup"):Connect(apply))
 table.insert(connections,sound.Destroying:Connect(function() for _,c in connections do c:Disconnect() end sounds[sound]=nil end))
 apply()
end
for _,container in {workspace,SoundService,playerGui,game:GetService("ReplicatedStorage")} do
 for _,item in container:GetDescendants() do route(item) end
 container.DescendantAdded:Connect(route)
end
local gui=make("ScreenGui",playerGui,{Name="GameSettings",ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,DisplayOrder=3000})
local GuiService=game:GetService("GuiService")
local topbarReady=false
local gear=make("TextButton",gui,{Name="SettingsButton",Size=UDim2.fromOffset(44,44),BackgroundColor3=Color3.fromRGB(20,19,23),BackgroundTransparency=0.15,BorderSizePixel=0,Text="",TextColor3=cream,TextSize=28,Font=Enum.Font.GothamMedium,AutoButtonColor=false,Visible=false})
make("UICorner",gear,{CornerRadius=UDim.new(1,0)})
make("UIStroke",gear,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=Color3.fromRGB(100,83,84),Thickness=1,Transparency=0.45})
local sketch=make("Frame",gear,{Name="SketchedGear",Position=UDim2.fromOffset(8,8),Size=UDim2.fromOffset(28,28),BackgroundTransparency=1})
local function inkLine(a,b,width,opacity,color)
 local delta=b-a
 local line=make("Frame",sketch,{Name="Ink",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromOffset((a.X+b.X)/2,(a.Y+b.Y)/2),Size=UDim2.fromOffset(delta.Magnitude+0.3,width),Rotation=math.deg(math.atan2(delta.Y,delta.X)),BorderSizePixel=0,BackgroundColor3=color or cream,BackgroundTransparency=1-opacity})
 make("UICorner",line,{CornerRadius=UDim.new(1,0)})
end
local function point(angle,radius)
 return Vector2.new(14+math.cos(angle)*radius,14+math.sin(angle)*radius)
end
local contour={}
for tooth=0,7 do
 for _,step in {{-0.5,9.1},{-0.28,9.1},{-0.23,12.2},{0.23,12.2},{0.28,9.1}} do
  table.insert(contour,point((tooth+step[1])*math.pi/4,step[2]))
 end
end
for i,a in contour do
 local b=contour[i%#contour+1]
 inkLine(a,b,1.45,0.94)
 if i%7==0 then inkLine(a+Vector2.new(0.55,0.55),b+Vector2.new(0.55,0.55),0.65,0.3) end
end
for i=0,11 do
 inkLine(point(i*math.pi/6,4.4),point((i+1)*math.pi/6,4.4),1.25,0.85)
end
inkLine(Vector2.new(6.5,19),Vector2.new(9,16.5),0.75,0.45)
inkLine(Vector2.new(18.5,10.5),Vector2.new(20.5,8.5),0.7,0.4)
inkLine(Vector2.new(11,25.5),Vector2.new(16,25.5),0.8,0.7,red)
local function positionSettingsButton()
 local safe=GuiService:GetInsetArea(Enum.ScreenInsets.TopbarSafeInsets)
 topbarReady=safe.Width>=52 and safe.Height>=44
 gear.Position=UDim2.fromOffset(safe.Min.X+8,safe.Max.Y-46)
end
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(positionSettingsButton)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(positionSettingsButton)
positionSettingsButton()
local opened=false
local visibility,visibilityVelocity=0,0
local baseScale=1
local overlay=make("CanvasGroup",gui,{Name="SettingsPanel",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=1,BorderSizePixel=0,Visible=false,GroupTransparency=1})
local blocker=make("TextButton",overlay,{Name="InputBlocker",Text="",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,AutoButtonColor=false,ZIndex=1})
local panel=make("Frame",overlay,{Name="Panel",ZIndex=2,Active=true,AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(470,460),BackgroundColor3=Color3.fromRGB(15,15,19),BorderSizePixel=0})
make("UIStroke",panel,{Color=Color3.fromRGB(94,62,66),Thickness=1})
local scale=make("UIScale",panel,{Scale=1})
local function resize()
 local s=gui.AbsoluteSize
 baseScale=math.min(1.3,(s.X-90)/540,(s.Y-110)/560)
 scale.Scale=baseScale*(0.975+0.025*visibility)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize) resize()
local function label(name,text,x,y,w,h,size,color)
 return make("TextLabel",panel,{Name=name,Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,TextColor3=color or cream,TextSize=size,Font=Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left})
end
label("Title","SETTINGS",24,18,360,42,27).Font=Enum.Font.Antique
label("CameraLabel","CAMERA VIEW",24,75,380,24,12,muted)
local function button(name,text,x,y,w,callback)
 local b=make("TextButton",panel,{Name=name,Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,44),BackgroundColor3=Color3.fromRGB(29,27,32),BorderSizePixel=0,TextColor3=cream,TextSize=14,Font=Enum.Font.GothamMedium,AutoButtonColor=false})
 make("UIStroke",b,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=Color3.fromRGB(80,64,68),Thickness=1})
 b.Activated:Connect(function() if opened then callback() end end)
 return b
end
local first,third
local function refreshView()
 local isThird=player:GetAttribute("PreferredCameraView")=="Third"
 first.UIStroke.Color=not isThird and red or Color3.fromRGB(80,64,68)
 third.UIStroke.Color=isThird and red or Color3.fromRGB(80,64,68)
 first.Text=not isThird and "✓  FIRST PERSON" or "FIRST PERSON"
 third.Text=isThird and "✓  THIRD PERSON" or "THIRD PERSON"
 cameraPreference.Apply()
end
first=button("FirstPerson","FIRST PERSON",24,103,205,function() player:SetAttribute("PreferredCameraView","First") end)
third=button("ThirdPerson","THIRD PERSON",241,103,205,function() player:SetAttribute("PreferredCameraView","Third") end)
local note=label("CameraNote","Seating and encounters temporarily control the view.",24,153,422,25,11,muted)
first.Visible=false third.Visible=false note.Visible=false
do local cl=panel:FindFirstChild("CameraLabel") if cl then cl.Visible=false end end
player:SetAttribute("PreferredCameraView","First")
local dragging
local sliders={}
local function volume(name,y)
 label(name.."Label",string.upper(name=="SFX" and "Sound effects" or "Music"),24,y,330,24,12,muted)
 local percent=label(name.."Value","100%",382,y,64,24,13,cream)
 percent.TextXAlignment=Enum.TextXAlignment.Right
 local hit=make("TextButton",panel,{Name=name.."Slider",Text="",Position=UDim2.fromOffset(24,y+25),Size=UDim2.fromOffset(422,40),BackgroundTransparency=1,AutoButtonColor=false})
 local track=make("Frame",hit,{Position=UDim2.fromOffset(0,17),Size=UDim2.new(1,0,0,5),BackgroundColor3=Color3.fromRGB(55,50,55),BorderSizePixel=0})
 local fill=make("Frame",track,{Name="Fill",Size=UDim2.fromScale(1,1),BackgroundColor3=red,BorderSizePixel=0})
 local knob=make("Frame",track,{Name="Knob",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(1,0.5),Size=UDim2.fromOffset(16,22),BackgroundColor3=cream,BorderSizePixel=0})
 make("UICorner",knob,{CornerRadius=UDim.new(0,3)})
 local function update(value)
  value=math.clamp(math.floor(value*100+0.5)/100,0,1)
  player:SetAttribute(name.."Volume",value)
  percent.Text=string.format("%d%%",math.floor(value*100+0.5))
  tween(fill,0.08,{Size=UDim2.fromScale(value,1)})
  tween(knob,0.08,{Position=UDim2.fromScale(value,0.5)})
  tween(groups[name],0.08,{Volume=value})
 end
 local function at(position) update((position.X-hit.AbsolutePosition.X)/math.max(hit.AbsoluteSize.X,1)) end
 hit.InputBegan:Connect(function(input)
  if not opened or dragging or (input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch) then return end
  dragging={input=input,at=at} at(input.Position)
 end)
 hit.InputBegan:Connect(function(input)
  if not opened then return end
  if input.KeyCode==Enum.KeyCode.Left or input.KeyCode==Enum.KeyCode.DPadLeft then update(player:GetAttribute(name.."Volume")-0.05)
  elseif input.KeyCode==Enum.KeyCode.Right or input.KeyCode==Enum.KeyCode.DPadRight then update(player:GetAttribute(name.."Volume")+0.05) end
 end)
 update(player:GetAttribute(name.."Volume"))
 sliders[name]=hit
end
volume("SFX",189) volume("Music",270)
UIS.InputChanged:Connect(function(input)
 if dragging and (input==dragging.input or (dragging.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement)) then dragging.at(input.Position) end
end)
UIS.InputEnded:Connect(function(input) if dragging and input==dragging.input then dragging=nil end end)
UIS.WindowFocusReleased:Connect(function() dragging=nil end)
local returning=false
local locked=false
local resumeServer=false
local controls
local savedMouse,savedIcon,savedPrompts,frozenCamera
local handoffFrom,handoffElapsed
local function releaseControls()
 if not locked then return end
 locked=false
 player:SetAttribute("SettingsOpen",false)
 CAS:UnbindAction("HouseSettingsLock")
 if player:GetAttribute("GameStarted")==true and not returning then
  if controls then controls:Enable() end
  UIS.MouseBehavior=savedMouse or Enum.MouseBehavior.Default
  UIS.MouseIconEnabled=savedIcon~=false
  game:GetService("ProximityPromptService").Enabled=savedPrompts~=false
  workspace.CurrentCamera.CameraType=Enum.CameraType.Custom
  cameraPreference.Apply()
  handoffFrom=frozenCamera handoffElapsed=0
  if resumeServer then remote:FireServer("Settings",false) end
 end
 resumeServer=false
end
task.spawn(function()
 local playerModule=player.PlayerScripts:WaitForChild("PlayerModule",10)
 if not playerModule then return end
 controls=require(playerModule):GetControls()
 if locked then controls:Disable() end
end)
local function setOpen(value,notify)
 if value and player:GetAttribute("MenuTransition") then return end
 if opened==value then
  if not value and notify==false then resumeServer=false end
  return
 end
 opened=value
 dragging=nil
 if value then
  handoffFrom=nil
  if not locked then
   savedMouse=UIS.MouseBehavior savedIcon=UIS.MouseIconEnabled
   savedPrompts=game:GetService("ProximityPromptService").Enabled or player:GetAttribute("SlendrinaActive")==true
   frozenCamera=workspace.CurrentCamera.CFrame
   locked=true
   player:SetAttribute("SettingsOpen",true)
   if controls then controls:Disable() end
   CAS:BindActionAtPriority("HouseSettingsLock",function() return Enum.ContextActionResult.Sink end,false,8000,Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,Enum.PlayerActions.CharacterJump,Enum.KeyCode.E,Enum.KeyCode.F)
   game:GetService("ProximityPromptService").Enabled=false
   if notify~=false then remote:FireServer("Settings",true) end
  end
  resumeServer=false
  overlay.Visible=true
 else
  resumeServer=notify~=false
 end
end
button("Close","RESUME",24,382,205,function() setOpen(false) end)
button("ReturnToMenu","MAIN MENU",241,382,205,function()
 if returning then return end
 returning=true
 menuControl:Fire("Return")
 setOpen(false,false)
end)
gear.Activated:Connect(function() if player:GetAttribute("GameStarted")==true and not returning then setOpen(not opened) end end)
UIS.InputBegan:Connect(function(input,processed)
 if processed or UIS:GetFocusedTextBox() or input.KeyCode~=Enum.KeyCode.P or player:GetAttribute("GameStarted")~=true or returning then return end
 setOpen(not opened)
end)
player:GetAttributeChangedSignal("PreferredCameraView"):Connect(refreshView)
for _,name in {"GameStarted","ChairTransition","ChairCameraPhase","SlendrinaActive","SlendrinaLocked","SlendrinaDying"} do player:GetAttributeChangedSignal(name):Connect(function() task.defer(cameraPreference.Apply) end) end
player:GetAttributeChangedSignal("GameStarted"):Connect(function()
 if player:GetAttribute("GameStarted")~=true then setOpen(false,false) else returning=false end
end)
remote.OnClientEvent:Connect(function(action)
 if action=="Returned" or action=="ReturnFailed" then returning=false end
end)
player.CharacterAdded:Connect(function() task.defer(cameraPreference.Apply) end)
RunService:BindToRenderStep("HouseSettingsCamera",Enum.RenderPriority.Last.Value+20,function(dt)
 local target=opened and 1 or 0
 local elapsed=math.min(dt,0.1)
 local omega=15
 local offset=visibility-target
 local velocityTerm=visibilityVelocity+omega*offset
 local decay=math.exp(-omega*elapsed)
 visibility=target+(offset+velocityTerm*elapsed)*decay
 visibilityVelocity=(visibilityVelocity-omega*velocityTerm*elapsed)*decay
 if math.abs(visibility-target)<0.002 and math.abs(visibilityVelocity)<0.04 then
  visibility=target visibilityVelocity=0
 end
 local alpha=math.clamp(visibility,0,1)
 overlay.GroupTransparency=1-alpha
 panel.Position=UDim2.new(0.5,0,0.5,14*(1-alpha))
 scale.Scale=baseScale*(0.975+0.025*alpha)
 sketch.Rotation=8*alpha
 gear.UIStroke.Color=Color3.fromRGB(100,83,84):Lerp(red,alpha)
 gear.Visible=topbarReady and player:GetAttribute("GameStarted")==true and not returning
 if not opened and visibility==0 then
  overlay.Visible=false
  releaseControls()
 end
 if locked and not returning and player:GetAttribute("GameStarted")==true then
  local camera=workspace.CurrentCamera
  camera.CameraType=Enum.CameraType.Scriptable camera.CFrame=frozenCamera
  UIS.MouseBehavior=Enum.MouseBehavior.Default UIS.MouseIconEnabled=true
 elseif handoffFrom then
  if returning or player:GetAttribute("GameStarted")~=true or player:GetAttribute("SlendrinaActive") or player:GetAttribute("ChairTransition") then
   handoffFrom=nil
  else
   handoffElapsed+=dt
   local t=math.clamp(handoffElapsed/0.22,0,1)
   local eased=t*t*(3-2*t)
   local camera=workspace.CurrentCamera
   camera.CFrame=handoffFrom:Lerp(camera.CFrame,eased)
   if t==1 then handoffFrom=nil end
  end
 end
end)
refreshView()
player:SetAttribute("GameSettingsReady",true)
local menuRoot=game.ReplicatedStorage:WaitForChild("SlendrinaMenu")
local MenuConfig=require(menuRoot:WaitForChild("Config"))
local Words=require(menuRoot:WaitForChild("Words"))
local IMG=MenuConfig.Images
local function img(k) local v=IMG[k] if type(v)~="string" or v=="" or v:find("__") then return "" end return v end
local FONT=MenuConfig.Font
local WHITE,GREY,RED=MenuConfig.White,MenuConfig.Grey,MenuConfig.Red
local NAVY,NAVYCARD,GLOW=MenuConfig.Navy,MenuConfig.NavyCard,MenuConfig.Glow
overlay.BackgroundColor3=NAVY overlay.BackgroundTransparency=.12
local shade=make("ImageLabel",overlay,{Name="Mask",Image=img("OverlayMask"),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ImageTransparency=1,Visible=false,ZIndex=1})
local grain=make("ImageLabel",overlay,{Name="Scratches",Image=img("Scratch"),ImageColor3=GLOW,Size=UDim2.new(1,1024,1,576),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Tile,TileSize=UDim2.fromOffset(1024,576),ImageTransparency=1,Visible=false,ZIndex=1})
task.spawn(function() while true do if overlay.Visible then grain.Position=UDim2.fromOffset(-math.random(0,1024),-math.random(0,576)) end task.wait(.09) end end)
panel.BackgroundTransparency=1
panel.UIStroke.Enabled=false
local frameArt=make("Frame",panel,{Name="ChalkFrame",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,40,1,40),BackgroundColor3=Color3.fromRGB(10,10,12),BackgroundTransparency=.25,BorderSizePixel=0,ZIndex=0})
make("UICorner",frameArt,{CornerRadius=UDim.new(0,10)})
make("UIStroke",frameArt,{Color=Color3.fromRGB(150,148,156),Thickness=1,Transparency=.45})
overlay.BackgroundTransparency=1
local logo=make("ImageLabel",panel,{Name="Logo",Image=img("LogoSlendrina"),AnchorPoint=Vector2.new(1,0),Position=UDim2.fromOffset(446,24),Size=UDim2.fromOffset(210,32),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit,ZIndex=3})
local function rule(y)
 local r=make("ImageLabel",panel,{Name="ChalkRule",Image=img("PanelLines"),ImageRectOffset=Vector2.new(0,0),ImageRectSize=Vector2.new(1024,7),Position=UDim2.fromOffset(24,y-2),Size=UDim2.fromOffset(422,5),BackgroundTransparency=1,ZIndex=3})
 if r.Image=="" then r.BackgroundTransparency=.4 r.BackgroundColor3=WHITE r.Size=UDim2.fromOffset(422,2) end
end
for _,y in {65,181,364,440} do rule(y) end
local borders={}
for _,item in panel:GetDescendants() do
 if item:IsA("TextLabel") or item:IsA("TextButton") then
  item.FontFace=FONT item.ZIndex=math.max(item.ZIndex,3)
  if item.Name=="Title" then item.Text="Settings" item.TextSize=38 item.TextColor3=WHITE
  elseif item.Name=="CameraNote" then item.TextSize=14 item.TextColor3=GREY
  elseif item:IsA("TextButton") then item.TextSize=20 item.TextColor3=WHITE
  elseif item.Name:find("Value") then item.TextSize=18 item.TextColor3=WHITE
  else item.TextSize=17 item.TextColor3=GREY end
 end
 if item:IsA("TextButton") and item:FindFirstChildOfClass("UIStroke") then
  item.BackgroundColor3=NAVYCARD item.BackgroundTransparency=.15
  item.UIStroke.Color=GLOW item.UIStroke.Transparency=.6
  local b=make("ImageLabel",item,{Name="SelectBorder",Image=img("CardBorder"),ImageColor3=RED,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,12,1,12),BackgroundTransparency=1,Visible=false,ZIndex=item.ZIndex+1})
  borders[item]=b
  item.MouseEnter:Connect(function() b.Visible=true tween(item,.2,{TextColor3=Color3.fromRGB(235,170,170)}) end)
  item.MouseLeave:Connect(function() tween(item,.25,{TextColor3=WHITE}) task.defer(function() refreshView() end) end)
 end
 if item.Name=="Fill" then item.BackgroundColor3=RED end
 if item.Name=="Knob" then item.BackgroundColor3=WHITE end
end
for _,s in panel:GetChildren() do
 if s:IsA("TextButton") and s.Name:find("Slider") then local track=s:FindFirstChildOfClass("Frame") if track then track.BackgroundColor3=Color3.fromRGB(38,44,78) end end
end
local baseRefresh=refreshView
refreshView=function()
 baseRefresh()
 local isThird=player:GetAttribute("PreferredCameraView")=="Third"
 for item,b in borders do
  if item==first then b.Visible=not isThird elseif item==third then b.Visible=isThird else b.Visible=false end
  item.UIStroke.Color=GLOW
 end
end
player:GetAttributeChangedSignal("PreferredCameraView"):Connect(refreshView)
refreshView()
local hint=make("TextLabel",panel,{Name="Hint",Text="P  Resume        Esc  Roblox menu",Position=UDim2.fromOffset(0,478),Size=UDim2.fromOffset(470,26),BackgroundTransparency=1,FontFace=FONT,TextSize=16,TextColor3=GREY,ZIndex=3})
gear.BackgroundColor3=NAVYCARD
gear.UIStroke.Color=GLOW
Words.bindAll(panel)
