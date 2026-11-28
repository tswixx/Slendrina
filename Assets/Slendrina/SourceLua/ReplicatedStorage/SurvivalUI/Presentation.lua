local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local Presentation={}
local active=setmetatable({},{__mode="k"})
function Presentation.Tween(item,seconds,properties)
 if active[item] then active[item]:Cancel() end
 local tween=TweenService:Create(item,TweenInfo.new(seconds,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut),properties)
 active[item]=tween
 tween:Play()
 return tween
end
function Presentation.Create(playerGui)
 local gui=Instance.new("ScreenGui")
 gui.Name="CinematicTransition" gui.ResetOnSpawn=false gui.IgnoreGuiInset=true gui.DisplayOrder=10000
 gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling gui.Parent=playerGui
 local shield=Instance.new("Frame")
 shield.Name="InputShield" shield.Size=UDim2.fromScale(1,1) shield.BackgroundTransparency=1 shield.Active=true shield.Visible=false shield.Parent=gui
 local aperture=Instance.new("NumberValue") aperture.Value=1 aperture.Parent=gui
 local lids={}
 for i=1,128 do
  local x=(i-.5)/128*2-1
  local curve=math.max(0,1-x*x)^.62
  local top=Instance.new("Frame") top.Name="UpperLid" top.BorderSizePixel=0 top.BackgroundColor3=Color3.new() top.Position=UDim2.fromScale((i-1)/128,0) top.Parent=shield
  local bottom=top:Clone() bottom.Name="LowerLid" bottom.AnchorPoint=Vector2.new(0,1) bottom.Position=UDim2.fromScale((i-1)/128,1) bottom.Parent=shield
  local upperFeather=Instance.new("Frame") upperFeather.Name="SoftLidEdge" upperFeather.Size=UDim2.new(1,0,0,14) upperFeather.Position=UDim2.fromScale(0,1) upperFeather.BorderSizePixel=0 upperFeather.BackgroundColor3=Color3.new() upperFeather.Parent=top
  local fade=Instance.new("UIGradient") fade.Rotation=90 fade.Transparency=NumberSequence.new(0,1) fade.Parent=upperFeather
  local lowerFeather=upperFeather:Clone() lowerFeather.AnchorPoint=Vector2.new(0,1) lowerFeather.Position=UDim2.new() lowerFeather.UIGradient.Rotation=270 lowerFeather.Parent=bottom
  lids[i]={top,bottom,curve,upperFeather,lowerFeather}
 end
 local dim=Instance.new("Frame") dim.Name="Fade" dim.Size=UDim2.fromScale(1,1) dim.BackgroundColor3=Color3.new() dim.BackgroundTransparency=1 dim.BorderSizePixel=0 dim.Parent=shield
 local function draw()
  for _,pair in lids do
   local height=math.clamp(.505*(1-aperture.Value)-.35*aperture.Value*pair[3],0,.505)
   pair[1].Size=UDim2.new(1/128,1,height,0) pair[2].Size=pair[1].Size
   pair[4].Visible=height>0 pair[5].Visible=height>0
  end
 end
 aperture.Changed:Connect(draw) draw()
 local api={}
 function api.Close()
  shield.Visible=true
  Presentation.Tween(dim,.45,{BackgroundTransparency=.45})
  Presentation.Tween(aperture,.65,{Value=0}).Completed:Wait()
  dim.BackgroundTransparency=0
  task.wait(.1)
 end
 function api.Open()
  shield.Visible=true aperture.Value=0 dim.BackgroundTransparency=0
  RunService.RenderStepped:Wait()
  Presentation.Tween(dim,.5,{BackgroundTransparency=1})
  Presentation.Tween(aperture,.95,{Value=1}).Completed:Wait()
  shield.Visible=false
 end
 function api.Intro()
  shield.Visible=true aperture.Value=1 dim.BackgroundTransparency=0
  Presentation.Tween(dim,1.2,{BackgroundTransparency=1}).Completed:Wait()
  shield.Visible=false
 end
 return api
end

function Presentation.Paper(parent,size,z)
 local paper=Instance.new("Frame") paper.Name="DarkPaper" paper.Size=size paper.BackgroundColor3=Color3.fromRGB(7,7,8) paper.BorderSizePixel=0 paper.ZIndex=z or 1 paper.Parent=parent
 return paper
end
function Presentation.Rule(parent,position,width,z)
 local rule=Instance.new("Frame") rule.Name="SmoothRule" rule.Position=position rule.Size=UDim2.new(width.Scale,width.Offset,0,2) rule.BackgroundColor3=Color3.fromRGB(231,226,216) rule.BackgroundTransparency=.38 rule.BorderSizePixel=0 rule.ZIndex=z or 1 rule.Parent=parent
 local corner=Instance.new("UICorner") corner.CornerRadius=UDim.new(1,0) corner.Parent=rule
 return rule
end
return Presentation
