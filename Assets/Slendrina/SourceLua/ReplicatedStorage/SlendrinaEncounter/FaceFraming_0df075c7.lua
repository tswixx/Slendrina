local Framing = {}
function Framing.Get(model)
 local head = model:FindFirstChild("Head")
 local right = model:FindFirstChild("RightEye",true)
 local left = model:FindFirstChild("LeftEye",true)
 if not head or not right or not left then return nil end
 local eyes = (right.Position+left.Position)*0.5
 local front = (right.Position-left.Position):Cross(Vector3.yAxis)
 if front.Magnitude < 0.001 then return nil end
 front = front.Unit
 if front:Dot(eyes-head.Position) < 0 then front = -front end
 local focus = head.Position-Vector3.yAxis*0.85
 local distance = math.max(5.5,head.Size.Y*3.24)
 return CFrame.lookAt(focus+front*distance,focus),focus,front
end
return Framing
