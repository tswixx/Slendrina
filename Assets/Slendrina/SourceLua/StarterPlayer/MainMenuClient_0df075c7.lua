local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local CAS=game:GetService("ContextActionService")
local StarterGui=game:GetService("StarterGui")
local MarketplaceService=game:GetService("MarketplaceService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local encounter=ReplicatedStorage:WaitForChild("SlendrinaEncounter")
local assets=ReplicatedStorage:WaitForChild("SurvivalUI")
local remote=encounter:WaitForChild("MenuEvent")
local cameraPreference=require(encounter:WaitForChild("SessionCamera"))
local menuRoot=ReplicatedStorage:WaitForChild("SlendrinaMenu")
local Config=require(menuRoot:WaitForChild("Config"))
local Words=require(menuRoot:WaitForChild("Words"))
local LobbyRequest=menuRoot:WaitForChild("Remotes"):WaitForChild("LobbyRequest")
local LobbyState=menuRoot:WaitForChild("Remotes"):WaitForChild("LobbyState")
local playerGui=player:WaitForChild("PlayerGui")
local FX=require(assets:WaitForChild("Presentation"))
local function INSTANT(obj,_,props) for k,v in props do obj[k]=v end return {Completed={Wait=function() end}} end
local eyes=FX.Create(playerGui)
local IMG=Config.Images
local WHITE,GREY,RED,GOLD=Config.White,Config.Grey,Config.Red,Config.Gold
local NAVY,NAVYCARD,GLOW=Config.Navy or Color3.new(),Config.NavyCard or Color3.fromRGB(8,8,9),Config.Glow or WHITE
local FONT=Config.Font
player:SetAttribute("MenuTransition",true)
local function img(key) local v=IMG[key] if type(v)~="string" or v=="" or v:find("__") then return "" end return v end
local function make(class,parent,props)
	local item=Instance.new(class)
	for k,v in props or {} do item[k]=v end
	item.Parent=parent
	return item
end
local function at(x,y,w,h) return {Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h)} end
local function merge(a,b) for k,v in b do a[k]=v end return a end
local gui
local smallLabels=setmetatable({},{__mode="k"})
local bigLabels=setmetatable({},{__mode="k"})
local function mobileBoost()
	local size=gui and gui.AbsoluteSize
	if not size or size.Y<=0 then return 1 end
	if size.Y<620 then return 1.55 end
	if size.Y<820 then return 1.25 end
	return 1
end
local function baseLabel(parent,name,text,x,y,w,h,size,color,align)
	return make("TextLabel",parent,merge({Name=name,Text=text,BackgroundTransparency=1,FontFace=FONT,TextSize=size,TextColor3=color or WHITE,
		TextXAlignment=align or Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd},at(x,y,w,h)))
end
local function label(parent,name,text,x,y,w,h,size,color,align)
	local t=baseLabel(parent,name,text,x,y,w,h,size,color,align)
	if size<30 then smallLabels[t]=size t.TextSize=math.floor(size*mobileBoost()) end
	return t
end
local function picture(parent,name,key,x,y,w,h,z)
	return make("ImageLabel",parent,merge({Name=name,Image=img(key),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Stretch,ZIndex=z or 1},at(x,y,w,h)))
end
local control=make("BindableEvent",playerGui,{Name="HouseMenuControl"})
gui=make("ScreenGui",playerGui,{Name="SlendrinaMainMenu",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=2000,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
local backdrop=make("Frame",gui,{Name="Backdrop",Size=UDim2.fromScale(1,1),BackgroundColor3=NAVY,BorderSizePixel=0,ZIndex=0})
local faceHolder=make("Frame",gui,{Name="GlitchFace",AnchorPoint=Vector2.new(1,0),Position=UDim2.fromScale(1,0),Size=UDim2.fromScale(.6,.5),BackgroundTransparency=1,ClipsDescendants=true,Visible=false,ZIndex=1})
local dimmer=make("Frame",gui,{Name="SceneDim",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=2})
local mask=make("ImageLabel",gui,{Name="Mask",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Image=img("OverlayMask"),ScaleType=Enum.ScaleType.Stretch,ZIndex=3})
if mask.Image=="" then
	mask.BackgroundTransparency=0 mask.BackgroundColor3=Color3.new()
	make("UIGradient",mask,{Rotation=0,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.2,.5),NumberSequenceKeypoint.new(.5,1),NumberSequenceKeypoint.new(1,1)})})
end
local lowerShade=make("Frame",gui,{Name="LowerShade",AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.fromScale(1,.55),BackgroundColor3=Color3.new(),BorderSizePixel=0,ZIndex=3,Visible=mask.Image==""})
local tint=make("Frame",gui,{Name="NightTint",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(22,24,44),BackgroundTransparency=.9,BorderSizePixel=0,ZIndex=3})
make("UIGradient",tint,{Rotation=35,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(1,.2)})})
local grain=make("ImageLabel",gui,{Name="Scratches",ImageColor3=GLOW,Size=UDim2.new(1,1024,1,576),BackgroundTransparency=1,Image=img("Scratch"),ScaleType=Enum.ScaleType.Tile,TileSize=UDim2.fromOffset(1024,576),ImageTransparency=.5,ZIndex=4,Visible=false})
local canvas=make("Frame",gui,{Name="Layout",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(1920,1080),BackgroundTransparency=1,ZIndex=5})
local uiScale=make("UIScale",canvas,{Scale=1})
local INK_FRAMES="rbxassetid://86022437135667"
local INKC=Color3.fromRGB(9,8,10)
local inkGui=make("ScreenGui",playerGui,{Name="InkTransition",IgnoreGuiInset=true,ResetOnSpawn=false,DisplayOrder=9000,Enabled=false})
local menuFade=make("Frame",inkGui,{Name="Fade",BackgroundColor3=INKC,BackgroundTransparency=1,BorderSizePixel=0,Size=UDim2.fromScale(1,1),ZIndex=0})
local inkFilm=make("ImageLabel",inkGui,{Name="Film",Image=INK_FRAMES,ImageColor3=INKC,BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ScaleType=Enum.ScaleType.Stretch,ImageRectSize=Vector2.new(512,288),ImageRectOffset=Vector2.new(512,576),ZIndex=1})
local function inkFrame(n)
	n=math.clamp(n,1,6)
	inkFilm.ImageRectOffset=Vector2.new(((n-1)%2)*512,math.floor((n-1)/2)*288)
end
local inkBusy=false
local function inkWipe(fn)
	if inkBusy then if fn then pcall(fn) end return end
	inkBusy=true
	inkFrame(6)
	inkGui.Enabled=true
	menuFade.BackgroundTransparency=1
	for n=5,1,-1 do inkFrame(n) task.wait(.05) end
	FX.Tween(menuFade,.12,{BackgroundTransparency=0})
	task.wait(.12)
	if fn then pcall(fn) end
	task.wait(.14)
	FX.Tween(menuFade,.32,{BackgroundTransparency=1})
	for n=2,6 do inkFrame(n) task.wait(.05) end
	inkGui.Enabled=false
	inkBusy=false
end
local function inkRun(fn) task.spawn(inkWipe,fn) end
local function resize()
	local s=gui.AbsoluteSize uiScale.Scale=math.min(s.X/1920,s.Y/1080)
	local boost=mobileBoost()
	for t,base in smallLabels do t.TextSize=math.floor(base*boost) end
	for t,base in bigLabels do t.TextSize=math.floor(base*(boost>1 and 1.3 or 1)) end
	local ps=canvas:FindFirstChild("ControlPrompts") local pscale=ps and ps:FindFirstChildOfClass("UIScale") if pscale then pscale.Scale=boost>1 and 1.5 or 1 end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
local logo=picture(canvas,"Logo","LogoSlendrina",40,176,820,118)
if logo.Image=="" then label(logo,"Fallback","SLENDRINA",0,0,820,118,110) end
local online=picture(logo,"Online","LogoOnline",0,0,0,0)
online.Position=UDim2.fromScale(.78,.935) online.Size=UDim2.fromScale(.184,.35) online.ImageTransparency=1
if online.Image=="" then local t=label(online,"Fallback","Online",0,0,0,0,48) t.Size=UDim2.fromScale(1,1) t.TextTransparency=1 end
local logoLeftPos,logoLeftAnchor=logo.Position,logo.AnchorPoint logo.ZIndex=10
local portraits=make("Frame",canvas,merge({Name="ServerPortraits",BackgroundTransparency=1},at(900,365,730,150)))
local lastPlayed=label(canvas,"LastPlayed","",46,330,800,34,24,GREY)
local panel=make("Frame",canvas,merge({Name="Panel",BackgroundTransparency=1},at(0,600,1920,480)))
local function rule(y)
	local r=picture(panel,"Rule","PanelLines",110,y-3,1660,7)
	if r.Image~="" then r.ImageRectOffset=Vector2.new(0,0) r.ImageRectSize=Vector2.new(1024,7)
	else r.BackgroundTransparency=.38 r.BackgroundColor3=Color3.fromRGB(231,226,216) r.Size=UDim2.fromOffset(1660,2) end
	return r
end
local s=make("Frame",panel,merge({Name="MainSection",BackgroundTransparency=1},at(0,17,1920,300)))
local top=rule(0) top.Parent=s
local header=make("Frame",s,merge({Name="Header",BackgroundTransparency=1},at(110,12,1200,46)))
make("UIListLayout",header,{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder})
local status=label(s,"Status","",760,12,1010,46,24,GREY,Enum.TextXAlignment.Right)
local clip=make("Frame",s,merge({Name="Row",BackgroundTransparency=1,ClipsDescendants=true},at(118,58,1660,232)))
local strip=make("Frame",clip,merge({Name="Strip",BackgroundTransparency=1},at(0,0,1660,232)))
local sections={{frame=s,header=header,status=status,clip=clip,strip=strip,cards={},scroll=0}}
local bottomRule=rule(400)
local function tabButton(parent,name,text,order)
	local b=make("TextButton",parent,{Name=name,Text=text,AutoButtonColor=false,BackgroundTransparency=1,FontFace=FONT,TextSize=40,TextColor3=WHITE,
		AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,46),LayoutOrder=order})
	return b
end
local chaptersTab=tabButton(sections[1].header,"ChaptersTab","Chapters",1)
local dot=make("TextLabel",sections[1].header,{Name="Dot",Text="•",BackgroundTransparency=1,FontFace=FONT,TextSize=26,TextColor3=GREY,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,46),LayoutOrder=2})
local serverTabBtn=tabButton(sections[1].header,"ServerTab","Server Tab",3)
bigLabels[chaptersTab]=40 bigLabels[serverTabBtn]=40
local prompts=make("Frame",canvas,merge({Name="ControlPrompts",BackgroundTransparency=1,AnchorPoint=Vector2.new(1,1)},at(1900,1070,420,56)))
make("UIScale",prompts,{Scale=1})
make("UIListLayout",prompts,{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Right,VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
local function prompt(name,key,fallback,text,order)
	local b=make("TextButton",prompts,{Name=name,Text="",AutoButtonColor=false,BackgroundTransparency=1,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,52),LayoutOrder=order})
	make("UIListLayout",b,{FillDirection=Enum.FillDirection.Horizontal,VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,6)})
	local icon=make("ImageLabel",b,{Name="Key",Image=img(key),BackgroundTransparency=1,Size=UDim2.fromOffset(44,44)}) icon.Visible=not (UIS.TouchEnabled and not UIS.KeyboardEnabled)
	if icon.Image=="" then make("TextLabel",icon,{Text=fallback,Size=UDim2.fromScale(1,1),BackgroundTransparency=1,FontFace=FONT,TextSize=24,TextColor3=WHITE}) make("UIStroke",icon,{Color=WHITE,Thickness=2}) make("UICorner",icon,{CornerRadius=UDim.new(1,0)}) end
	local t=make("TextLabel",b,{Name="Label",Text=text,BackgroundTransparency=1,FontFace=FONT,TextSize=36,TextColor3=WHITE,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.fromOffset(0,52)})
	make("UIPadding",b,{PaddingRight=UDim.new(0,18)})
	return b,t
end
local selectPrompt,selectText=prompt("SelectPrompt","KeyE","E","Select",1)
local backPrompt,backText=prompt("BackPrompt","KeyBack","⌫","Back",2)
local hint=label(canvas,"Hint","",110,1030,1100,36,20,GREY)
local toastLabel=label(canvas,"Toast","",110,560,1400,34,24,WHITE)
toastLabel.TextTransparency=1
local page="Welcome"
local tab="Chapters"
local section=1
local index={Welcome=1,Chapters=1,Server=1,Difficulty=table.find(Config.Difficulties,Config.DefaultDifficulty) or 2}
local lobbies={}
local pending,returning,closed,uiBusy=false,false,false,false
local controls,frozenCamera
local promptService=game:GetService("ProximityPromptService")
local originalPrompts=promptService.Enabled
local oldBackpack=true
pcall(function() oldBackpack=StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack) end)
local function myLobby()
	for _,l in lobbies do for _,m in l.Members do if m.UserId==player.UserId then return l end end end
end
local function chapterById(id) for _,c in Config.Chapters do if c.Id==id then return c end end end
local function isOnline() return tab=="Server" or myLobby()~=nil end
local toastToken=0
local function toast(text)
	toastToken+=1 local token=toastToken
	toastLabel.Text=text toastLabel.TextTransparency=0
	task.delay(2.6,function() if token==toastToken then INSTANT(toastLabel,.5,{TextTransparency=1}) end end)
end
local function rowItems(which)
	if which=="Welcome" then
		return {{kind="mode",mode="Story",title="Story Mode",sub="Play the chapters on your own.",art="ModeStory"},{kind="mode",mode="Online",title="Online",sub="Host or join a server with other players.",art="ModeOnline"},{kind="mode",mode="Shop",title="Shop",sub="Masks, clothing and abilities.",art="ModeShop"},{kind="mode",mode="Credits",title="Credits",sub="The people who made Slendrina."}}
	elseif which=="Chapters" then
		local list={} for _,c in Config.Chapters do table.insert(list,{kind="chapter",chapter=c}) end return list
	elseif which=="Server" then
		local list={} local mine=myLobby()
		if mine then table.insert(list,{kind="lobby",lobby=mine,mine=true}) else table.insert(list,{kind="create"}) end
		for _,l in lobbies do if l~=mine then table.insert(list,{kind="lobby",lobby=l}) end end
		return list
	elseif which=="Difficulty" then
		local list={} for _,d in Config.Difficulties do table.insert(list,{kind="difficulty",difficulty=d}) end return list
	end
	return {}
end
local function rowName(s) if page=="Welcome" then return "Welcome" elseif page=="Credits" then return "Credits" end return tab=="Server" and "Server" or "Chapters" end
local CARD_W,CARD_H,STEP=285,205,305
local function darkCard(parent,i)
	local c=make("TextButton",parent,merge({Name="Card"..i,Text="",AutoButtonColor=false,BackgroundColor3=NAVYCARD,BorderSizePixel=0},at((i-1)*STEP+10,14,CARD_W,CARD_H)))
	make("UIStroke",c,{Name="Line",Color=GLOW,Transparency=.6,Thickness=2,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
	return c
end
local function artCard(parent,i,key)
	local c=make("ImageButton",parent,merge({Name="Card"..i,Image=img(key),AutoButtonColor=false,BackgroundColor3=Color3.fromRGB(8,8,9),BorderSizePixel=0,ScaleType=Enum.ScaleType.Stretch},at((i-1)*STEP+10,14,CARD_W,CARD_H)))
	return c
end
local function headshot(parent,userId,x,y,size,gold)
	local a=make("ImageLabel",parent,merge({Name="Avatar"..userId,Image="rbxthumb://type=AvatarHeadShot&id="..userId.."&w=150&h=150",BackgroundColor3=Color3.fromRGB(15,15,17)},at(x,y,size,size)))
	make("UICorner",a,{CornerRadius=UDim.new(1,0)})
	make("UIStroke",a,{Color=gold and GOLD or Color3.fromRGB(70,70,74),Thickness=gold and 4 or 2})
	if gold then
		local glow=make("ImageLabel",a,{Name="GoldGlow",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(1.52,1.52),BackgroundTransparency=1,Image="rbxassetid://77147284133563",ZIndex=a.ZIndex+1})
	end
	return a
end
local function buildCard(parent,i,item)
	local c
	if item.kind=="chapter" then
		local ch=item.chapter
		if ch.Locked or not ch.Card then c=artCard(parent,i,"CardLocked") if c.Image=="" then c.BackgroundColor3=Color3.fromRGB(8,8,9) label(c,"Q","???",0,0,CARD_W,CARD_H,54,WHITE,Enum.TextXAlignment.Center) end
		else c=artCard(parent,i,ch.Card) if c.Image=="" then label(c,"Title",ch.Name,16,10,250,40,34) end end
	elseif item.kind=="difficulty" then
		c=artCard(parent,i,"CardFrame")
		if c.Image=="" then c.BackgroundColor3=NAVYCARD make("UIStroke",c,{Color=GLOW,Transparency=.6,Thickness=2}) end
		local stare={Easy="4 second stare",Medium="3 second stare",Hard="2 second stare"}
		local marks={Easy="I",Medium="II",Hard="III"}
		label(c,"Mark",marks[item.difficulty] or "",0,34,CARD_W,60,50,GREY,Enum.TextXAlignment.Center)
		label(c,"Title",item.difficulty,0,98,CARD_W,52,40,WHITE,Enum.TextXAlignment.Center)
		label(c,"Sub",stare[item.difficulty] or "",0,148,CARD_W,26,18,GREY,Enum.TextXAlignment.Center)
	elseif item.kind=="mode" then
		local slots={{10,14,570,330},{600,14,570,330},{1190,14,460,157},{1190,187,460,157}}
		local slot=slots[i] or slots[1]
		if item.art and img(item.art)~="" then
			c=artCard(parent,i,item.art) c.ScaleType=Enum.ScaleType.Crop c.ImageColor3=Color3.fromRGB(235,232,225)
		else
			c=artCard(parent,i,"CardFrame") if c.Image=="" then c.BackgroundColor3=NAVYCARD end
		end
		c.Position=UDim2.fromOffset(slot[1],slot[2]) c.Size=UDim2.fromOffset(slot[3],slot[4])
		local shade=make("Frame",c,{Name="Shade",AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.new(1,0,0,70),BackgroundColor3=Color3.new(),BorderSizePixel=0,ZIndex=2})
		make("UIGradient",shade,{Rotation=90,Transparency=NumberSequence.new(1,.2)})
		local t=label(c,"Title",item.title,22,slot[4]-58,slot[3]-40,46,34) t.ZIndex=3
	elseif item.kind=="create" then
		c=darkCard(parent,i)
		label(c,"Plus","+",0,30,CARD_W,90,90,WHITE,Enum.TextXAlignment.Center)
		label(c,"Title","Host a server",0,130,CARD_W,40,28,WHITE,Enum.TextXAlignment.Center)
		label(c,"Sub","Up to "..Config.MaxLobbySize.." players",0,168,CARD_W,24,18,GREY,Enum.TextXAlignment.Center)
	elseif item.kind=="lobby" then
		local l=item.lobby local ch=l.Chapter and chapterById(l.Chapter)
		c=artCard(parent,i,ch and ch.Card or "") c.ImageColor3=Color3.fromRGB(90,90,90)
		headshot(c,l.Owner,CARD_W/2-45,18,90,true)
		local ownerLabel=label(c,"Title",(item.mine and "Your server" or (l.OwnerName.."'s server")),10,118,CARD_W-20,34,28,item.mine and WHITE or GOLD,Enum.TextXAlignment.Center)
		label(c,"Sub",string.format("%d/%d  ·  %s",#l.Members,l.Max,ch and ch.Name or "No map yet"),10,156,CARD_W-20,26,18,GREY,Enum.TextXAlignment.Center)
	end
	local border=make("ImageLabel",c,{Name="SelectBorder",Image=img("CardBorder"),BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(1,14,1,14),ImageColor3=RED,Visible=false,ZIndex=5})
	if border.Image=="" then border.BackgroundTransparency=1 make("UIStroke",border,{Color=RED,Thickness=3}) end
	make("UIScale",c,{Name="Pop"})
	return c
end
local refresh
local activate
local creditsFrame=make("Frame",sections[1].frame,merge({Name="Credits",BackgroundTransparency=1,Visible=false},at(118,64,1660,340)))
local function creditColumn(x,title,list)
	label(creditsFrame,title,title,x,0,700,48,38,WHITE)
	for k,entry in list do
		local line=label(creditsFrame,"Entry",entry[1],x,52+(k-1)*50,300,44,26,WHITE)
		line.AutomaticSize=Enum.AutomaticSize.X line.TextTruncate=Enum.TextTruncate.None
		if entry[2] then label(creditsFrame,"Role",entry[2],x+470,52+(k-1)*50,620,44,22,GREY) end
	end
end
creditColumn(0,"Developers",Config.Credits and Config.Credits.Developers or {})
creditColumn(1200,"Testers",Config.Credits and Config.Credits.Testers or {})
local faceLayers,faceBars={},{}
local function buildFace()
	local src=encounter:FindFirstChild("MenuPortrait") or workspace:FindFirstChild("Slendrina")
	if not src then return end
	local tints={{Color3.fromRGB(222,225,236),0},{Color3.fromRGB(255,40,40),.55},{Color3.fromRGB(40,220,255),.6}}
	for i,t in tints do
		local vp=make("ViewportFrame",faceHolder,{Name="Layer"..i,Size=UDim2.fromScale(1,1),BackgroundColor3=NAVY,BackgroundTransparency=i==1 and 0 or 1,
			ImageColor3=t[1],ImageTransparency=t[2],Ambient=Color3.fromRGB(200,200,205),LightColor=Color3.new(1,1,1),ZIndex=i})
		local world=make("WorldModel",vp)
		local model=src:Clone()
		for _,d in model:GetDescendants() do
			if d:IsA("LuaSourceContainer") or d:IsA("ParticleEmitter") or d:IsA("Sound") then d:Destroy()
			elseif d:IsA("BasePart") then d.Anchored=true if d.Name=="Hair" or d:FindFirstAncestorOfClass("Accessory") then d.Transparency=1 end end
		end
		model.Parent=world
		local head=model:FindFirstChild("Head",true)
		local cam=make("Camera",vp,{FieldOfView=30})
		vp.CurrentCamera=cam
		if head and head:IsA("BasePart") then
			local look=head.CFrame.LookVector
			local target=head.Position+head.CFrame.UpVector*.3
			cam.CFrame=CFrame.lookAt(target+look*3.6,target)
			vp.LightDirection=-look+Vector3.new(0,-.5,0)
		end
		faceLayers[i]={vp=vp,cam=cam,base=cam.CFrame}
	end
	for i=1,46 do make("Frame",faceHolder,{Name="Scanline",Position=UDim2.fromScale(0,(i-1)/46),Size=UDim2.new(1,0,0,2),BackgroundColor3=Color3.new(),BackgroundTransparency=.55,BorderSizePixel=0,ZIndex=6}) end
	for i=1,5 do table.insert(faceBars,make("Frame",faceHolder,{Name="GlitchBar",BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,Visible=false,ZIndex=7})) end
	local edge=make("Frame",faceHolder,{Name="EdgeFade",Size=UDim2.fromScale(1,1),BackgroundColor3=NAVY,BorderSizePixel=0,ZIndex=8})
	make("UIGradient",edge,{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.28,1),NumberSequenceKeypoint.new(1,1)})})
end
buildFace()
for i,l in faceLayers do l.vp.Position=UDim2.fromOffset(0,0) l.cam.FieldOfView=30 if i>1 then l.vp.Visible=false else l.vp.ImageTransparency=0 l.vp.ImageColor3=Color3.fromRGB(222,225,236) end end
for _,b in faceBars do b.Visible=false end
task.spawn(function()
	local burstUntil,nextBurst=0,os.clock()+1.2
	while true do
		local dt=task.wait(1/30)
		if false then
			local now=os.clock()
			if now>nextBurst then burstUntil=now+math.random(8,30)/100 nextBurst=now+math.random(7,30)/10 end
			local burst=now<burstUntil
			local amp=burst and 38 or 3
			local breathe=math.sin(now*.8)*.6
			for i,l in faceLayers do
				local jx=(i==1 and (burst and math.random(-10,10) or 0)) or math.random(-amp,amp)
				local jy=burst and math.random(-4,4) or 0
				l.vp.Position=UDim2.fromOffset(jx,jy)
				l.cam.FieldOfView=30+breathe+(burst and math.random(-2,2) or 0)
				if i>1 then l.vp.ImageTransparency=burst and .35 or (i==2 and .6 or .65) end
			end
			faceLayers[1].vp.ImageTransparency=(burst and math.random()<.35) and .5 or (math.random()<.03 and .25 or 0)
			faceLayers[1].vp.ImageColor3=(burst and math.random()<.2) and Color3.fromRGB(255,120,120) or Color3.fromRGB(222,225,236)
			for _,b in faceBars do
				b.Visible=burst and math.random()<.6
				if b.Visible then
					b.Position=UDim2.fromScale(math.random()*.3,math.random())
					b.Size=UDim2.new(math.random(40,100)/100,0,0,math.random(2,14))
					b.BackgroundColor3=math.random()<.5 and Color3.new() or Color3.fromRGB(220,220,220)
					b.BackgroundTransparency=math.random(20,70)/100
				end
			end
		end
	end
end)
local function applyScene()
	local hover
	if page=="Library" and tab=="Chapters" and section==1 then hover=rowItems("Chapters")[index.Chapters] end
	local dim=0
	if hover and hover.chapter and hover.chapter.Locked then dim=.55 end
	INSTANT(dimmer,.3,{BackgroundTransparency=1-dim})
end
local function renderPortraits()
	for _,v in portraits:GetChildren() do v:Destroy() end
	local l=myLobby()
	if not l and tab=="Server" and page=="Library" and section==1 then local it=rowItems("Server")[index.Server] if it and it.lobby then l=it.lobby end end
	if not l or page=="Welcome" then return end
	local others={}
	for _,m in l.Members do if m.UserId~=l.Owner then table.insert(others,m) end end
	local order={}
	for k,m in others do if k%2==1 then table.insert(order,1,m) else table.insert(order,m) end end
	table.insert(order,math.floor(#others/2)+1,{UserId=l.Owner,Name=l.OwnerName})
	local size,gap=110,120
	local startX=365-(#order*gap)/2
	for k,m in order do
		local owner=m.UserId==l.Owner
		local s=owner and 120 or size
		local a=headshot(portraits,m.UserId,startX+(k-1)*gap+(size-s)/2,(owner and 0 or 5),s,owner)
	end
end
local function sectionLayout()
	local lib=page=="Library"
	local big=page=="Welcome" or page=="Credits"
	local expanded1=section==1 or not lib
	local s1=sections[1]
	local h1=big and 420 or (expanded1 and 300 or 82)
	INSTANT(panel,.3,{Position=UDim2.fromOffset(0,big and 470 or 600)})
	s1.clip.Size=UDim2.fromOffset(1660,big and 350 or 232) s1.strip.Size=s1.clip.Size
	creditsFrame.Visible=page=="Credits"
	s1.strip.Visible=page~="Credits"
	INSTANT(bottomRule,.25,{Position=UDim2.fromOffset(110,(lib and 17+h1 or 17+h1)-3)})
	s1.clip.Visible=expanded1
end
local function updateSelection(s)
	local sec=sections[s]
	local name=rowName(s)
	local sel=index[name]
	for i,c in sec.cards do
		local on=(s==section) and i==sel
		c.SelectBorder.Visible=on
		INSTANT(c.Pop,.18,{Scale=on and 1.03 or 1})
	end
	local card=sec.cards[sel]
	if card then
		local x=card.Position.X.Offset
		local w=card.Size.X.Offset
		local view=1660
		local scroll=sec.scroll
		if x+scroll<10 then scroll=10-x elseif x+w+scroll>view-10 then scroll=view-10-w-x end
		sec.scroll=scroll
		INSTANT(sec.strip,.25,{Position=UDim2.fromOffset(scroll,0)})
	end
end
local function describe()
	local name=rowName(section)
	local item=rowItems(name)[index[name]]
	local status,sel,back="", "Select","Back"
	local mine=myLobby()
	local owner=mine and mine.Owner==player.UserId
	if item then
		if item.kind=="mode" then status=item.sub sel="Select"
		elseif item.kind=="chapter" then
			local ch=item.chapter
			if ch.Locked then status="Locked — this chapter hasn't been revealed yet." sel="Select"
			elseif mine and not owner then status="Waiting for the server owner to pick the map." sel="Select"
			elseif mine then status=(mine.Chapter==ch.Id and "Chosen map. " or "")..(ch.Subtitle or ch.Name) sel="Pick"
			else status=ch.Subtitle or ch.Name sel="Play" end
		elseif item.kind=="difficulty" then status="Choose your difficulty" sel=(mine and "Start server" or "Start")
		elseif item.kind=="create" then status="Host a server — you'll be the owner in the middle." sel="Host"
		elseif item.kind=="lobby" then
			local l=item.lobby
			if item.mine then status=owner and (l.Chapter and "Select to start everyone." or "Pick a map in Chapters.") or "Waiting for "..l.OwnerName.." to start." sel=owner and "Start" or "Select"
			else status=string.format("%s's server  ·  %d/%d players",l.OwnerName,#l.Members,l.Max) sel="Join" end
		end
	end
	if page=="Welcome" then back="" end
	if page=="Credits" then status="Thank you for playing." sel="" end
	if page=="Library" and section==1 and tab=="Server" and mine then back="Leave" end
	sections[section].status.Text=(page=="Welcome") and "" or status
	if page=="Welcome" then hint.Text=status end
	selectText.Text=sel selectPrompt.Visible=sel~="" and selectPrompt.Key.Visible
	backText.Text=back backPrompt.Visible=back~=""
end
local function rebuild(s)
	local sec=sections[s]
	for _,c in sec.cards do c:Destroy() end
	sec.cards={}
	local name=rowName(s)
	local items=rowItems(name)
	index[name]=math.clamp(index[name] or 1,1,math.max(1,#items))
	for i,item in items do
		local c=buildCard(sec.strip,i,item)
		sec.cards[i]=c
		c.MouseEnter:Connect(function() if closed or pending then return end if section~=s then section=s sectionLayout() end index[name]=i refresh(false) end)
		c.Activated:Connect(function() if closed or pending or uiBusy then return end local already=section==s and index[name]==i section=s index[name]=i refresh(false) if already then task.defer(function() activate() end) end end)
	end
end
function refresh(full)
	if full~=false then rebuild(1) end
	local lib=page=="Library"
	chaptersTab.Visible=lib dot.Visible=lib
	serverTabBtn.Visible=lib
	chaptersTab.TextColor3=(tab=="Chapters") and WHITE or GREY
	serverTabBtn.TextColor3=(tab=="Server") and WHITE or GREY
	if page=="Welcome" then chaptersTab.Visible=true chaptersTab.Text="Main Menu" chaptersTab.TextColor3=WHITE
	elseif page=="Credits" then chaptersTab.Visible=true chaptersTab.Text="Credits" chaptersTab.TextColor3=WHITE
	else chaptersTab.Text="Chapters" end
	local on=isOnline() and page~="Welcome"
	INSTANT(online,.4,{ImageTransparency=on and 0 or 1})
	local fb=online:FindFirstChild("Fallback") if fb then INSTANT(fb,.4,{TextTransparency=on and 0 or 1}) end
	local lp=player:GetAttribute("LastChapter")
	lastPlayed.Text=(page=="Welcome" and lp) and ("Last played — "..lp) or ""
	hint.Text=(page=="Library" and UIS.KeyboardEnabled) and "Q / Tab  switch tab     A / D  browse" or ""
	sectionLayout()
	updateSelection(1)
	describe()
	applyScene()
	renderPortraits()
end
local function call(action,arg)
	local ok,success,msg=pcall(function() return LobbyRequest:InvokeServer(action,arg) end)
	if not ok then toast("Server didn't answer — try again.") return false end
	if not success and msg then toast(msg) end
	return success
end
local function setPage(p) page=p section=1 refresh() end
do local basePage=setPage setPage=function(p) if p==page then basePage(p) return end inkRun(function() basePage(p) end) end end
local function begin(difficulty)
	if pending or closed then return end
	local mine=myLobby()
	if mine then
		if mine.Owner~=player.UserId then toast("Only the server owner can start.") return end
		if call("Start",difficulty) then pending=true player:SetAttribute("MenuTransition",true) task.spawn(function() eyes.Close() end)
			task.delay(8,function() if pending and not closed and not returning then pending=false eyes.Open() player:SetAttribute("MenuTransition",false) toast("Could not start. Please try again.") end end) end
		return
	end
	pending=true
	toast("Entering the house…")
	player:SetAttribute("MenuTransition",true)
	task.spawn(function()
		eyes.Close()
		remote:FireServer("Start",difficulty,"House")
		task.delay(8,function()
			if pending and not closed and not returning then
				pending=false toast("Could not start. Please try again.")
				eyes.Open() player:SetAttribute("MenuTransition",false)
			end
		end)
	end)
end
function activate()
	if pending or closed or uiBusy then return end
	local name=rowName(section)
	local item=rowItems(name)[index[name]]
	if not item then return end
	local mine=myLobby()
	if item.kind=="mode" then
		if item.mode=="Credits" then setPage("Credits") return end
		if item.mode=="Shop" then
			local openEvent = ReplicatedStorage:FindFirstChild("OpenShop")
			if openEvent then openEvent:Fire() else if _G.OpenYeOldeShoppe then _G.OpenYeOldeShoppe() end end
			return
		end
		tab=item.mode=="Online" and "Server" or "Chapters" index.Server=1 setPage("Library")
	elseif item.kind=="chapter" then
		local ch=item.chapter
		if ch.Locked or not ch.Playable then toast("This chapter has not been released yet.") return end
		if mine then
			if mine.Owner~=player.UserId then toast("Only "..mine.OwnerName.." can pick the map.") return end
			if mine.Chapter~=ch.Id and call("SetChapter",ch.Id) then toast(ch.Name.." chosen. Start from the Server Tab.") end
			tab="Server" index.Server=1 refresh()
			return
		end
		begin(Config.DefaultDifficulty)
	elseif item.kind=="difficulty" then
		begin(item.difficulty)
	elseif item.kind=="create" then
		if call("Create") then toast("Server created — pick a map in Chapters, then start.") end
	elseif item.kind=="lobby" then
		if item.mine then
			if item.lobby.Owner~=player.UserId then toast("Waiting for "..item.lobby.OwnerName.." to start.") return end
			if not item.lobby.Chapter then tab="Chapters" refresh() toast("Pick a map first.") return end
			begin(Config.DefaultDifficulty)
		else
			if call("Join",item.lobby.Id) then toast("Joined "..item.lobby.OwnerName.."'s server.") end
		end
	end
end
local function back()
	if pending or closed or uiBusy then return end
	if page=="Credits" then setPage("Welcome") return end
	if page=="Library" then
		if tab=="Server" and myLobby() then call("Leave") return end
		setPage("Welcome")
	end
end
local function move(dx)
	local name=rowName(section)
	local n=#rowItems(name)
	index[name]=math.clamp((index[name] or 1)+dx,1,math.max(1,n))
	refresh(false)
end
local function moveSection(dy)
	return
end
local function switchTab(t)
	if page~="Library" then return end
	tab=t or (tab=="Chapters" and "Server" or "Chapters")
	section=1 refresh()
end
do local baseTab=switchTab switchTab=function(t) if page~="Library" then return end local want=t or (tab=="Chapters" and "Server" or "Chapters") if want==tab then return end inkRun(function() baseTab(want) end) end end
chaptersTab.Activated:Connect(function() if page=="Library" then switchTab("Chapters") end end)
serverTabBtn.Activated:Connect(function() switchTab("Server") end)
selectPrompt.Activated:Connect(function() activate() end)
backPrompt.Activated:Connect(function() back() end)
LobbyState.OnClientEvent:Connect(function(list,message)
	if list then lobbies=list if not closed then refresh() end end
	if message then toast(message) end
end)
task.spawn(function() local ok,success,list=pcall(function() return LobbyRequest:InvokeServer("Get") end) if ok and success and list then lobbies=list refresh() end end)
local menuCameraPart
local function menuCameraCFrame()
	if menuCameraPart==nil then
		local part=workspace:FindFirstChild(Config.MenuCameraName,true)
		menuCameraPart=(part and part:IsA("BasePart")) and part or false
	end
	return menuCameraPart and menuCameraPart.CFrame or nil
end
local function lockMenu()
	promptService.Enabled=false
	if controls then controls:Disable() end
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false) end)
	CAS:BindActionAtPriority("HouseMenuLock",function() return Enum.ContextActionResult.Sink end,false,7000,Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,Enum.PlayerActions.CharacterJump)
	CAS:BindActionAtPriority("SlendrinaMenuNav",function(_,state,input)
		if state==Enum.UserInputState.Begin and not (pending or closed or uiBusy or player:GetAttribute("MenuTransition") or UIS:GetFocusedTextBox()) then
			local k=input.KeyCode
			if k==Enum.KeyCode.Right or k==Enum.KeyCode.D or k==Enum.KeyCode.DPadRight then move(1)
			elseif k==Enum.KeyCode.Left or k==Enum.KeyCode.A or k==Enum.KeyCode.DPadLeft then move(-1)
			end
		end
		return Enum.ContextActionResult.Sink
	end,false,8000,Enum.KeyCode.A,Enum.KeyCode.D,Enum.KeyCode.Left,Enum.KeyCode.Right,Enum.KeyCode.DPadLeft,Enum.KeyCode.DPadRight)
	RunService:UnbindFromRenderStep("HouseMenuCamera")
	RunService:BindToRenderStep("HouseMenuCamera",Enum.RenderPriority.Camera.Value+10,function()
		local camera=workspace.CurrentCamera
		if camera then frozenCamera=menuCameraCFrame() or frozenCamera or camera.CFrame camera.CameraType=Enum.CameraType.Scriptable camera.CFrame=frozenCamera end
		UIS.MouseBehavior=Enum.MouseBehavior.Default UIS.MouseIconEnabled=true
	end)
end
task.spawn(function()
	while true do
		if gui.Enabled then grain.Position=UDim2.fromOffset(-math.random(0,1024),-math.random(0,576)) end
		task.wait(.09)
	end
end)
local function finish()
	if closed or returning or player:GetAttribute("GameStarted")~=true then return end
	closed=true pending=false gui.Enabled=false
	CAS:UnbindAction("SlendrinaMenuNav")
	RunService:UnbindFromRenderStep("HouseMenuCamera")
	promptService.Enabled=false
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,oldBackpack) end)
	local camera=workspace.CurrentCamera
	if camera then
		camera.CameraSubject=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		camera.CameraType=Enum.CameraType.Custom
		local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local head=player.Character and player.Character:FindFirstChild("Head")
		if root then
			local eye=head and head.Position or root.Position+Vector3.new(0,1.5,0)
			camera.CFrame=CFrame.lookAt(eye,eye+root.CFrame.LookVector)
		end
	end
	cameraPreference.Apply()
	task.spawn(function()
		RunService.RenderStepped:Wait() RunService.RenderStepped:Wait()
		task.wait(.18) eyes.Open()
		promptService.Enabled=originalPrompts
		CAS:UnbindAction("HouseMenuLock")
		if controls then controls:Enable() end
		player:SetAttribute("MenuTransition",false)
	end)
end
local function returned(failed)
	returning=false closed=false pending=false gui.Enabled=true
	tab="Chapters" page="Welcome" section=1 refresh() lockMenu()
	task.spawn(function() eyes.Open() player:SetAttribute("MenuTransition",false) end)
	if failed then toast("Character reset failed. Please try again.") end
end
local function requestReturn(kind)
	if kind~="Return" or returning or player:GetAttribute("GameStarted")~=true then return end
	returning=true pending=true
	player:SetAttribute("MenuTransition",true)
	task.spawn(function()
		eyes.Close() gui.Enabled=true frozenCamera=nil
		toast("Returning to the menu…")
		lockMenu() remote:FireServer("Return")
	end)
end
control.Event:Connect(requestReturn)
playerGui.ChildRemoved:Connect(function(child)
	if child==control then task.defer(function()
			control=make("BindableEvent",playerGui,{Name="HouseMenuControl"})
			control.Event:Connect(requestReturn)
		end) end
end)
remote.OnClientEvent:Connect(function(kind)
	if kind=="Started" then finish() elseif kind=="Returned" or kind=="ReturnFailed" then returned(kind=="ReturnFailed") end
end)
player:GetAttributeChangedSignal("GameStarted"):Connect(finish)
local SoundService=game:GetService("SoundService")
local function makeSound(name,id,volume,category)
	local sound=SoundService:FindFirstChild(name) or Instance.new("Sound")
	sound.Name=name sound.SoundId=id or "" sound.Looped=true sound.Volume=volume or .5
	sound:SetAttribute("AudioCategory",category)
	sound.Parent=SoundService
	return sound
end
local fuzz=makeSound("MenuFuzz",Config.MenuFuzzSoundId,Config.MenuFuzzVolume,"Music")
local houseMusic=makeSound("HouseChapterMusic",Config.HouseMusicId,Config.HouseMusicVolume,"Music")
local function fade(sound,on,goal)
	if sound.SoundId=="" then return end
	if on and not sound.IsPlaying then sound.Volume=0 sound:Play() end
	local t=FX.Tween(sound,on and 1.2 or .8,{Volume=on and goal or 0})
	if not on then task.spawn(function() t.Completed:Wait() if sound.Volume==0 then sound:Stop() end end) end
end
local function updateAudio()
	local inMenu=gui.Enabled and player:GetAttribute("GameStarted")~=true
	local inHouse=player:GetAttribute("GameStarted")==true and player:GetAttribute("GameChapter")=="House" and not player:GetAttribute("GamePaused")
	fade(fuzz,inMenu,Config.MenuFuzzVolume)
	fade(houseMusic,inHouse,Config.HouseMusicVolume)
end
gui:GetPropertyChangedSignal("Enabled"):Connect(updateAudio)
for _,name in {"GameStarted","GameChapter","GamePaused"} do player:GetAttributeChangedSignal(name):Connect(updateAudio) end
task.defer(updateAudio)
UIS.InputBegan:Connect(function(input,processed)
	if processed or pending or closed or uiBusy or player:GetAttribute("MenuTransition") or UIS:GetFocusedTextBox() then return end
	local k=input.KeyCode
	if k==Enum.KeyCode.E or k==Enum.KeyCode.Return or k==Enum.KeyCode.ButtonA then activate()
	elseif k==Enum.KeyCode.Q or k==Enum.KeyCode.Tab or k==Enum.KeyCode.ButtonL1 or k==Enum.KeyCode.ButtonR1 then switchTab()
	elseif k==Enum.KeyCode.Backspace or k==Enum.KeyCode.ButtonB then back() end
end)
UIS.InputBegan:Connect(function(input,processed)
	if input.KeyCode~=Enum.KeyCode.Backspace or processed or UIS:GetFocusedTextBox() then return end
	if closed and not returning and player:GetAttribute("GameStarted")==true then requestReturn("Return") end
end)
task.spawn(function() local module=player.PlayerScripts:WaitForChild("PlayerModule",10) if module then controls=require(module):GetControls() if not closed then controls:Disable() end end end)
resize() refresh() lockMenu()
Words.bindAll(gui)
task.spawn(function() while true do
		faceHolder.Visible=gui.Enabled and page~="Welcome"
		if page=="Welcome" then logo.AnchorPoint=Vector2.new(.5,0) logo.Position=UDim2.new(.5,0,0,34) else logo.AnchorPoint=logoLeftAnchor logo.Position=logoLeftPos end
		task.wait(.05) end end)
player:SetAttribute("MainMenuReady",true)
if player:GetAttribute("GameStarted") then finish() else task.spawn(function() eyes.Intro() player:SetAttribute("MenuTransition",false) end) end
