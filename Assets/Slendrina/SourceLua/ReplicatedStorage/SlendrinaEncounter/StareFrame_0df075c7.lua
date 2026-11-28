local StareFrame = {}
function StareFrame.Create(parent)
 local root=Instance.new("Frame")
 root.Name="StareFrame"
 root.Size=UDim2.fromScale(1,1)
 root.BackgroundTransparency=1
 root.BorderSizePixel=0
 root.ZIndex=5
 root.Visible=false
 root.Parent=parent
 local edges={}
 local function edge(name,position,size,rotation,weight)
  local f=Instance.new("Frame")
  f.Name=name
  f.Position=position
  f.Size=size
  f.BorderSizePixel=0
  f.BackgroundColor3=Color3.fromRGB(104,5,12)
  f.ZIndex=5
  f.Parent=root
  local g=Instance.new("UIGradient")
  g.Rotation=rotation
  g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(0.35,0.3),NumberSequenceKeypoint.new(1,1)})
  g.Parent=f
  table.insert(edges,{frame=f,weight=weight})
 end
 edge("Left",UDim2.fromScale(0,0),UDim2.fromScale(0.17,1),0,0.85)
 edge("Right",UDim2.fromScale(0.83,0),UDim2.fromScale(0.17,1),180,0.85)
 edge("Top",UDim2.fromScale(0,0),UDim2.fromScale(1,0.18),90,0.65)
 edge("Bottom",UDim2.fromScale(0,0.82),UDim2.fromScale(1,0.18),270,0.65)
 local cue=Instance.new("TextLabel")
 cue.Name="HorizontalEscapeHint"
 cue.AnchorPoint=Vector2.new(0.5,1)
 cue.Position=UDim2.fromScale(0.5,0.88)
 cue.Size=UDim2.fromScale(0.7,0.05)
 cue.BackgroundTransparency=1
 cue.Font=Enum.Font.GothamMedium
 cue.Text="<   MOVE MOUSE LEFT OR RIGHT   >"
 cue.TextColor3=Color3.fromRGB(242,225,220)
 cue.TextStrokeTransparency=0.45
 cue.TextScaled=true
 cue.ZIndex=6
 cue.Parent=root
 local limit=Instance.new("UITextSizeConstraint")
 limit.MinTextSize=10
 limit.MaxTextSize=19
 limit.Parent=cue
 local track=Instance.new("Frame")
 track.Name="EscapeProgress"
 track.AnchorPoint=Vector2.new(0.5,0)
 track.Position=UDim2.fromScale(0.5,0.9)
 track.Size=UDim2.fromScale(0.2,0.004)
 track.BorderSizePixel=0
 track.BackgroundColor3=Color3.fromRGB(52,30,31)
 track.ZIndex=6
 track.Parent=root
 local fill=Instance.new("Frame")
 fill.Name="Fill"
 fill.Size=UDim2.fromScale(0,1)
 fill.BorderSizePixel=0
 fill.BackgroundColor3=Color3.fromRGB(223,173,163)
 fill.ZIndex=7
 fill.Parent=track
 local api={}
 function api.Update(intensity,progress,canEscape,reduced)
  intensity=math.clamp(intensity,0,1)
  root.Visible=intensity>0.001
  local pulse=reduced and 1 or 0.94+0.06*math.sin(os.clock()*4)
  for _,item in edges do item.frame.BackgroundTransparency=1-math.clamp((0.2+intensity*0.8)*item.weight*pulse,0,1) end
  cue.Visible=canEscape and root.Visible
  track.Visible=cue.Visible
  fill.Size=UDim2.fromScale(math.clamp(progress or 0,0,1),1)
 end
 function api.Destroy() root:Destroy() end
 return api
end
return StareFrame
