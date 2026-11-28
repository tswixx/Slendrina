local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local package = game:GetService("ReplicatedStorage"):WaitForChild("SurvivalUI")
local remote = package:WaitForChild("Action")
local states = {}
local joinOrder = {}
local function updateHost()
 local owner=game.PrivateServerOwnerId
 package:SetAttribute("SessionHostUserId",owner>0 and owner or (joinOrder[1] and joinOrder[1].UserId or 0))
end
local function numberSetting(name, fallback, minimum)
 local value = package:GetAttribute(name)
 return typeof(value) == "number" and math.max(minimum or 0, value) or fallback
end
local function alive(player)
 local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
 return hum and hum.Health > 0 and hum
end
local function active(player)
 return player:GetAttribute("GameStarted") == true and player:GetAttribute("RoundStatus") == "Playing" and alive(player)
end
local function publish(player, state)
 player:SetAttribute("RoundRemaining", math.max(0, state.remaining))
 player:SetAttribute("TorchPower", math.max(0, state.power))
end
local function stop(player, reason)
 local state = states[player]
 if not state then return end
 state.on = false
 player:SetAttribute("TorchOn", false)
 player:SetAttribute("RoundStatus", reason)
 publish(player, state)
end
local function begin(player)
 local state = states[player]
 if not state then return end
 state.remaining = numberSetting("RoundDuration", 600, 1)
 state.power = 100
 state.on = false
 state.collected = {}
 state.inventory:ClearAllChildren()
 player:SetAttribute("RoundDuration", state.remaining)
 player:SetAttribute("RoundStatus", "Playing")
 player:SetAttribute("TorchOn", false)
 player:SetAttribute("KeysCollected", 0)
 player:SetAttribute("KeysRequired", numberSetting("KeysRequired", 0, 0))
 publish(player, state)
end
local function setup(player)
 if states[player] then return end
 table.insert(joinOrder,player)
 updateHost()
 local inventory = Instance.new("Folder")
 inventory.Name = "SurvivalInventory"
 inventory.Parent = player
 states[player] = {remaining=0,power=100,on=false,collected={},inventory=inventory,lastToggle=0}
 player:SetAttribute("RoundStatus", "Menu")
 player:SetAttribute("TorchOn", false)
 player:SetAttribute("KeysCollected", 0)
 player:SetAttribute("KeysRequired", numberSetting("KeysRequired", 0, 0))
 publish(player, states[player])
 player:GetAttributeChangedSignal("GameStarted"):Connect(function()
  if player:GetAttribute("GameStarted") == true then begin(player) else stop(player,"Menu") end
 end)
 local function characterAdded(character)
  local hum = character:WaitForChild("Humanoid",10)
  if hum then hum.Died:Connect(function()
   if player.Character == character and player:GetAttribute("RoundStatus") == "Playing" then stop(player,"Defeated") end
  end) end
 end
 player.CharacterAdded:Connect(characterAdded)
 if player.Character then task.spawn(characterAdded,player.Character) end
 if player:GetAttribute("GameStarted") == true then begin(player) end
end
Players.PlayerAdded:Connect(setup)
for _,player in Players:GetPlayers() do setup(player) end
Players.PlayerRemoving:Connect(function(player)
 states[player]=nil
 local index=table.find(joinOrder,player)
 if index then table.remove(joinOrder,index) end
 updateHost()
end)
remote.OnServerEvent:Connect(function(player, action)
 if action ~= "ToggleTorch" or not active(player) or player:GetAttribute("GamePaused") then return end
 local state = states[player]
 local now = os.clock()
 if now-state.lastToggle < 0.2 then return end
 state.lastToggle = now
 state.on = not state.on and state.power > 0
 player:SetAttribute("TorchOn",state.on)
end)
local accumulator = 0
RunService.Heartbeat:Connect(function(dt)
 accumulator += dt
 if accumulator < 0.1 then return end
 local elapsed = accumulator
 accumulator = 0
 for player,state in states do
  if not active(player) or player:GetAttribute("GamePaused") then continue end
  state.remaining = math.max(0,state.remaining-elapsed)
  if state.on then
   state.power = math.max(0,state.power-elapsed*numberSetting("TorchDrainPerSecond",0.5))
   if state.power <= 0 then state.on=false player:SetAttribute("TorchOn",false) end
  end
  publish(player,state)
  if state.remaining <= 0 then
   stop(player,"TimeUp")
   player:SetAttribute("GamePaused",true)
   local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
   if root then root.Anchored=true end
  end
 end
end)

local torchHook=Instance.new("BindableFunction")
torchHook.Name="AddTorchPower"
torchHook.Parent=game:GetService("ServerStorage"):WaitForChild("MenuServerHooks")
torchHook.OnInvoke=function(player,amount)
 local state=states[player]
 if not state or state.power>=100 then return false end
 state.power=math.min(100,state.power+amount)
 publish(player,state)
 return true
end
