local Players=game:GetService("Players")
local UserInputService=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local GuiService=game:GetService("GuiService")
local player=Players.LocalPlayer
-- first person: the mouse is locked by default so looking around just works.
-- F frees the cursor (for clicking UI) and F again locks it back.
local locked=true
local function blocked()
	return player:GetAttribute("SettingsOpen") or player:GetAttribute("GamePaused") or player:GetAttribute("GameStarted")~=true or player:GetAttribute("SlendrinaLocked")==true or player:GetAttribute("SlendrinaDying")==true or player:GetAttribute("SlendrinaActive")==true or player:GetAttribute("ChairTransition")==true or player:GetAttribute("ChairCameraPhase")=="Moving" or GuiService.MenuIsOpen
end
UserInputService.InputBegan:Connect(function(input,processed)
	if input.KeyCode~=Enum.KeyCode.F or processed or UserInputService:GetFocusedTextBox() or blocked() then return end
	locked=not locked
	player:SetAttribute("MouseLocked",locked)
end)
-- every new round starts locked again
player:GetAttributeChangedSignal("GameStarted"):Connect(function()
	if player:GetAttribute("GameStarted")==true then locked=true player:SetAttribute("MouseLocked",true) end
end)
RunService:BindToRenderStep("ManualMouseLock",Enum.RenderPriority.Last.Value,function()
	if blocked() then return end
	if UserInputService:GetFocusedTextBox() then
		UserInputService.MouseBehavior=Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled=true
		return
	end
	UserInputService.MouseBehavior=locked and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled=not locked
end)
player:SetAttribute("MouseLocked",locked)
