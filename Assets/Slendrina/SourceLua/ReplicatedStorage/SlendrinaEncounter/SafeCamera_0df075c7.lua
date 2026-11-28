local SafeCamera = {}
function SafeCamera.Move(origin,destination,character,model)
 local params = RaycastParams.new()
 params.FilterType = Enum.RaycastFilterType.Exclude
 local excluded = {}
 if character then table.insert(excluded,character) end
 params.FilterDescendantsInstances = excluded
 local offset = destination-origin
 local distance = offset.Magnitude
 if distance < 0.001 then return destination end
 local direction = offset/distance
 local traveled = 0
 local probes = {Vector3.zero,Vector3.new(0.25,0,0),Vector3.new(-0.25,0,0),Vector3.new(0,0.25,0),Vector3.new(0,-0.25,0)}
 while traveled < distance do
  local length = math.min(1000,distance-traveled)
  local nearest
  for _,probe in probes do
   local point = origin+direction*traveled+probe
   local hit = workspace:Raycast(point,direction*length,params)
   while hit and hit.Instance:IsA("BasePart") and hit.Instance.Transparency >= 0.98 do
    table.insert(excluded,hit.Instance)
    params.FilterDescendantsInstances = excluded
    hit = workspace:Raycast(point,direction*length,params)
   end
   if hit then nearest = math.min(nearest or math.huge,(hit.Position-point).Magnitude) end
  end
  if nearest then return origin+direction*math.max(0,traveled+nearest-0.35) end
  traveled += length
 end
 return destination
end
return SafeCamera
