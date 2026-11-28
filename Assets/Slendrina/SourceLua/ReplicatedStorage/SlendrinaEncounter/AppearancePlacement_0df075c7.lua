local Placement = {}
local function inView(point,camera,fov,aspect)
 local p=camera:PointToObjectSpace(point)
 if -p.Z <= 0.05 then return false end
 local half=math.tan(math.rad(fov*0.5))*(-p.Z)
 return math.abs(p.Y)<=half*1.1 and math.abs(p.X)<=half*aspect*1.1
end
function Placement.BoxInView(frame,size,camera,fov,aspect)
 local vertical=math.tan(math.rad(fov*0.5))*1.1
 local horizontal=vertical*aspect
 local points={}
 for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
  table.insert(points,camera:PointToObjectSpace(frame:PointToWorldSpace(size*Vector3.new(x,y,z)*0.5)))
 end end end
 for plane=1,5 do
  local outside=true
  for _,p in points do
   local depth=-p.Z
   local value
   if plane==1 then value=depth-0.05
   elseif plane==2 then value=p.X+depth*horizontal
   elseif plane==3 then value=-p.X+depth*horizontal
   elseif plane==4 then value=p.Y+depth*vertical
   else value=-p.Y+depth*vertical end
   if value>=0 then outside=false break end
  end
  if outside then return false end
 end
 return true
end
function Placement.Find(template,position,camera,fov,aspect,excluded,random)
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude
 params.FilterDescendantsInstances=excluded
 params.RespectCanCollide=true
 local overlap=OverlapParams.new()
 overlap.FilterType=Enum.RaycastFilterType.Exclude
 overlap.FilterDescendantsInstances=excluded
 local pivot=template:GetPivot()
 local bounds,size=template:GetBoundingBox()
 local relative=pivot:ToObjectSpace(bounds)
 local right=template:FindFirstChild("RightEye",true)
 local left=template:FindFirstChild("LeftEye",true)
 local head=template:FindFirstChild("Head")
 if not right or not left or not head then return nil end
 local front=(right.Position-left.Position):Cross(Vector3.yAxis).Unit
 if front:Dot((right.Position+left.Position)*0.5-head.Position)<0 then front=-front end
 for attempt=1,96 do
  local angle=random:NextNumber(0,math.pi*2)
  local radius=random:NextNumber(5,8)
  local candidate=position+Vector3.new(math.sin(angle)*radius,0,math.cos(angle)*radius)
  local floor=workspace:Raycast(candidate+Vector3.new(0,8,0),Vector3.new(0,-24,0),params)
  if not floor or floor.Normal.Y<0.85 or math.abs(floor.Position.Y-position.Y)>8 then continue end
  local ceiling=workspace:Raycast(floor.Position+Vector3.new(0,0.3,0),Vector3.new(0,80,0),params)
  if not ceiling then continue end
  local direction=position-floor.Position
  direction=Vector3.new(direction.X,0,direction.Z).Unit
  local yaw=math.atan2(direction.X,direction.Z)-math.atan2(front.X,front.Z)
  local target=CFrame.new(floor.Position)*CFrame.Angles(0,yaw,0)*pivot.Rotation
  local box=target*relative
  local half=(math.abs(box.RightVector.Y)*size.X+math.abs(box.UpVector.Y)*size.Y+math.abs(box.LookVector.Y)*size.Z)*0.5
  target+=Vector3.new(0,floor.Position.Y+0.08-(box.Position.Y-half),0)
  box=target*relative
  if Placement.BoxInView(box,size,camera,fov,aspect) then continue end
  local blocked=false
  for _,part in workspace:GetPartBoundsInBox(box,size-Vector3.new(0.05,0.08,0.05),overlap) do
   if part.CanCollide then blocked=true break end
  end
  if blocked then continue end
  for x=-1,1,2 do for z=-1,1,2 do
   local corner=box:PointToWorldSpace(Vector3.new(x*size.X*0.42,0,z*size.Z*0.42)) local point=Vector3.new(corner.X,floor.Position.Y+0.5,corner.Z)
   local support=workspace:Raycast(point,Vector3.new(0,-1,0),params)
   if not support or support.Normal.Y<0.85 or math.abs(support.Position.Y-floor.Position.Y)>0.3 then blocked=true end
  end end
  if blocked then continue end
  local sight=workspace:Raycast(position+Vector3.new(0,1.5,0),floor.Position+Vector3.new(0,3,0)-(position+Vector3.new(0,1.5,0)),params)
  if sight then continue end
  return target,box,size
 end
 return nil
end
function Placement.FacePlayer(model,position,excluded)
 local head=model:FindFirstChild("Head")
 local right=model:FindFirstChild("RightEye",true)
 local left=model:FindFirstChild("LeftEye",true)
 if not head or not right or not left then return nil end
 local separation=Vector3.new(position.X-head.Position.X,0,position.Z-head.Position.Z)
 if separation.Magnitude<4.5 then return nil end
 local front=(right.Position-left.Position):Cross(Vector3.yAxis).Unit
 if front:Dot((right.Position+left.Position)*0.5-head.Position)<0 then front=-front end
 local from=model:GetPivot()
 local localHead=from:PointToObjectSpace(head.Position)
 local localFront=from:VectorToObjectSpace(front)
 local target=from
 for iteration=1,2 do
  local toPlayer=position-target:PointToWorldSpace(localHead)
  toPlayer=Vector3.new(toPlayer.X,0,toPlayer.Z).Unit
  local current=target:VectorToWorldSpace(localFront)
  local yaw=math.atan2(toPlayer.X,toPlayer.Z)-math.atan2(current.X,current.Z)
  target=CFrame.new(target.Position)*CFrame.Angles(0,yaw,0)*target.Rotation
 end
 local bounds,size=model:GetBoundingBox()
 local box=target*from:ToObjectSpace(bounds)
 local overlap=OverlapParams.new()
 overlap.FilterType=Enum.RaycastFilterType.Exclude overlap.FilterDescendantsInstances=excluded
 for _,part in workspace:GetPartBoundsInBox(box,size-Vector3.new(0.05,0.08,0.05),overlap) do if part.CanCollide then return nil end end
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude params.FilterDescendantsInstances=excluded params.RespectCanCollide=true
 local half=(math.abs(box.RightVector.Y)*size.X+math.abs(box.UpVector.Y)*size.Y+math.abs(box.LookVector.Y)*size.Z)*0.5
 local bottom=box.Position.Y-half
 for x=-1,1,2 do for z=-1,1,2 do
  local corner=box:PointToWorldSpace(Vector3.new(x*size.X*0.42,0,z*size.Z*0.42))
  local floor=workspace:Raycast(Vector3.new(corner.X,bottom+0.4,corner.Z),Vector3.new(0,-1,0),params)
  if not floor or floor.Normal.Y<0.85 or math.abs(floor.Position.Y-bottom)>0.3 then return nil end
 end end
 return target
end
return Placement
