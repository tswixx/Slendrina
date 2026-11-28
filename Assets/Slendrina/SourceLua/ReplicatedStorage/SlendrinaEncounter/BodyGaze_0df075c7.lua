local Gaze = {}
local samples = {Vector3.zero,Vector3.new(0.8,0,0),Vector3.new(-0.8,0,0),Vector3.new(0,0.8,0),Vector3.new(0,-0.8,0),Vector3.new(0,0,0.8),Vector3.new(0,0,-0.8)}
local function trace(origin,point,params)
 local offset = point-origin
 local distance = offset.Magnitude
 if distance < 0.01 then return nil end
 local direction = offset/distance
 local traveled = 0
 while traveled < distance do
  local length = math.min(14000,distance-traveled)
  local hit = workspace:Raycast(origin+direction*traveled,direction*length,params)
  if hit then
   if hit.Instance:IsA("BasePart") and (hit.Instance:GetAttribute("AppearanceTransparency") or hit.Instance.Transparency) >= 0.98 then
    local filter = params.FilterDescendantsInstances
    table.insert(filter,hit.Instance)
    params.FilterDescendantsInstances = filter
    continue
   end
   return hit
  end
  traveled += length
 end
end
function Gaze.Find(origin,direction,character,angle,camera,targetModel)
 local model = targetModel or workspace:FindFirstChild("Slendrina")
 if not model then return nil end
 local params = RaycastParams.new()
 params.FilterType = Enum.RaycastFilterType.Exclude
 local excluded=character and {character} or {}
 if model.Parent and model.Parent.Name=="SlendrinaAppearances" then for _,other in model.Parent:GetChildren() do if other~=model then table.insert(excluded,other) end end end
 params.FilterDescendantsInstances=excluded
 local bounds,size = model:GetBoundingBox()
 local direct = trace(origin,origin+direction*((bounds.Position-origin).Magnitude+size.Magnitude),params)
 if direct and direct.Instance:IsDescendantOf(model) then return direct.Position end
 local threshold = math.cos(math.rad(angle))
 local best,bestDot
 for _,part in model:GetDescendants() do
  if part:IsA("BasePart") and (part:GetAttribute("AppearanceTransparency") or part.Transparency) < 0.98 then
   for _,sample in samples do
    local point = part.CFrame:PointToWorldSpace(sample*part.Size*0.5)
    local offset = point-origin
    if offset.Magnitude > 0.01 then
     local dot = direction:Dot(offset.Unit)
     local onscreen = true
     if camera then local _,visible = camera:WorldToViewportPoint(point) onscreen = visible end
     if onscreen and dot >= threshold and (not bestDot or dot > bestDot) then
      local hit = trace(origin,point,params)
      if not hit or hit.Instance:IsDescendantOf(model) then
       best = point
       bestDot = dot
      end
     end
    end
   end
  end
 end
 return best
end
return Gaze
