local Motion = {}
function Motion.Sample(from,finish,elapsed,dropDuration,settleDuration)
 if elapsed >= dropDuration+settleDuration then return finish,0,true,true end
 local t = math.clamp(elapsed/dropDuration,0,1)
 local rotation = t*t*(3-2*t)
 local frame = CFrame.new(from.Position:Lerp(finish.Position,t*t))*from.Rotation:Lerp(finish.Rotation,rotation)
 local rebound = 0
 if elapsed >= dropDuration then
  local u = math.clamp((elapsed-dropDuration)/settleDuration,0,1)
  rebound = 0.42*math.exp(-2.8*u)*math.abs(math.sin(2*math.pi*u))*(1-u)*(1-u)
  frame = finish+Vector3.new(0,rebound,0)
 end
 return frame,rebound,elapsed >= dropDuration,elapsed >= dropDuration+settleDuration
end
return Motion
