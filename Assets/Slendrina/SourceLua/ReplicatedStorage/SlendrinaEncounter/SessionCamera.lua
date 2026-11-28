local Players=game:GetService("Players")
local M={}
function M.Apply()
 local player=Players.LocalPlayer
 if not player or player:GetAttribute("GameStarted")~=true or player:GetAttribute("SettingsOpen") or player:GetAttribute("SlendrinaActive") or player:GetAttribute("SlendrinaLocked") or player:GetAttribute("SlendrinaDying") or player:GetAttribute("ChairTransition") or player:GetAttribute("ChairCameraPhase")=="Moving" then return end
 local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
 local seated=h and h.SeatPart and h.SeatPart:GetAttribute("HoldChair")
 if player:GetAttribute("PreferredCameraView")~="First" then player:SetAttribute("PreferredCameraView","First") end
 if false then
  player.CameraMaxZoomDistance=14
  player.CameraMinZoomDistance=6
  player.CameraMode=Enum.CameraMode.Classic
 else
  player.CameraMinZoomDistance=0.5
  player.CameraMaxZoomDistance=0.5
  player.CameraMode=Enum.CameraMode.LockFirstPerson
 end
end
return M
