local UI={}
local cream=Color3.fromRGB(232,226,209)
local function make(kind,parent,p)
 local v=Instance.new(kind) for k,x in p do v[k]=x end v.Parent=parent return v
end
local function frame(p,x,y,w,h,c)
 return make("Frame",p,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=c,BorderSizePixel=0})
end
local function round(v,r) make("UICorner",v,{CornerRadius=UDim.new(r or 1,0)}) return v end
local function ring(p,x,y,w,c,t)
 local v=round(frame(p,x,y,w,w,c)) v.BackgroundTransparency=1
 make("UIStroke",v,{Color=c,Thickness=t or 2,Transparency=.08}) return v
end
local function line(p,x1,y1,x2,y2,t,c)
 local dx,dy=x2-x1,y2-y1
 local v=frame(p,(x1+x2)/2,(y1+y2)/2,math.sqrt(dx*dx+dy*dy),t,c)
 v.AnchorPoint=Vector2.new(.5,.5) v.Rotation=math.deg(math.atan2(dy,dx)) round(v) return v
end
local function label(p,s,x,y,w,h,size,c)
 return make("TextLabel",p,{Text=s,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),TextSize=size,Font=Enum.Font.Antique,TextColor3=c,BackgroundTransparency=1})
end
function UI.Icon(parent,name,kind,x,y,w,h,button,color)
 local item=make("CanvasGroup",parent,{Name=name,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1})
 local canvas=make("Frame",item,{Size=UDim2.fromOffset(100,100),BackgroundTransparency=1})
 make("UIScale",canvas,{Scale=w/100})
 local c=color or ({Health=Color3.fromRGB(226,28,108),Keys=Color3.fromRGB(246,177,28),Torch=Color3.fromRGB(0,217,210)})[kind] or cream
 local uploaded=script.Parent:GetAttribute(kind.."Image")
 if typeof(uploaded)=="string" and uploaded~="" then
  make("ImageLabel",canvas,{Name="Icon",Image=uploaded,Size=UDim2.fromOffset(100,100),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit,ImageColor3=(color and math.max(color.R,color.G,color.B)<.35) and color or Color3.new(1,1,1)})
 elseif kind=="Clock" then
  local face=round(frame(canvas,4,4,92,92,cream))
  make("UIGradient",face,{Rotation=120,Color=ColorSequence.new(Color3.fromRGB(239,234,217),Color3.fromRGB(123,132,124))})
  ring(canvas,3,3,94,Color3.fromRGB(42,46,43),3) ring(canvas,7,7,86,Color3.fromRGB(79,84,75),.6)
  local ink=Color3.fromRGB(43,54,49)
  for i=0,59 do local a=math.rad(i*6-90) local r=i%5==0 and 39 or 41 line(canvas,50+math.cos(a)*r,50+math.sin(a)*r,50+math.cos(a)*43,50+math.sin(a)*43,i%5==0 and .7 or .3,ink) end
  for i,s in {"XII","I","II","III","IV","V","VI","VII","VIII","IX","X","XI"} do local a=math.rad((i-1)*30-90) label(canvas,s,40+math.cos(a)*32,43+math.sin(a)*32,20,14,10,ink) end
 else
  round(frame(canvas,5,5,90,90,Color3.fromRGB(9,10,11)))
  ring(canvas,5,5,90,c,2) ring(canvas,11,11,78,c,.75) ring(canvas,18,18,64,c,1.5)
  if kind=="Health" then
   local body=frame(canvas,37,42,26,26,c) body.Rotation=45
   round(frame(canvas,31,33,27,27,c)) round(frame(canvas,45,33,27,27,c))
   line(canvas,51,36,47,47,2,Color3.new()) line(canvas,47,47,55,53,2,Color3.new()) line(canvas,55,53,50,65,2,Color3.new())
  elseif kind=="Keys" then
   ring(canvas,47,48,20,c,4) line(canvas,51,53,31,32,5,c) line(canvas,35,36,40,31,4,c) line(canvas,40,41,45,36,4,c)
  elseif kind=="Torch" then
   line(canvas,58,29,41,51,7,c) line(canvas,41,51,58,49,7,c) line(canvas,58,49,42,71,7,c)
  elseif kind=="Bag" then
   local body=frame(canvas,33,35,34,37,c) round(body,.17)
   ring(canvas,43,26,14,c,3)
   line(canvas,33,48,67,48,3,Color3.fromRGB(11,11,12)) line(canvas,50,47,50,55,3,Color3.fromRGB(11,11,12))
  end
 end
 if button then
  local hit=make("TextButton",item,{Name="Input",Size=UDim2.fromScale(1,1),Text="",BackgroundTransparency=1,AutoButtonColor=false})
  return item,hit
 end
 return item
end
function UI.Keycap(parent,value,x,y)
 local c=round(frame(parent,x,y,28,28,cream))
 ring(parent,x-3,y-3,34,cream,1)
 if value=="Back" then line(c,7,16,21,16,2,Color3.new()) line(c,7,12,7,16,2,Color3.new()) line(c,21,12,21,16,2,Color3.new())
 else label(c,value,0,-1,28,28,23,Color3.new()) end
 return c
end
function UI.Scene(parent,name,x,y,w,h)
 local view=make("ViewportFrame",parent,{Name=name,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=Color3.fromRGB(9,10,12),BorderSizePixel=0,Ambient=Color3.fromRGB(114,111,106),LightColor=Color3.fromRGB(225,215,191),LightDirection=Vector3.new(-.4,-1,-.25)})
 local cam=make("Camera",view,{FieldOfView=58}) view.CurrentCamera=cam
 local source=game.ReplicatedStorage.SurvivalUI:FindFirstChild("HouseMenuScene")
 if source then
  local model=source:Clone() model.Parent=view
  cam.CFrame=source:GetAttribute("ViewCFrame") or CFrame.new(0,8,20)
 end
 return view
end
return UI
