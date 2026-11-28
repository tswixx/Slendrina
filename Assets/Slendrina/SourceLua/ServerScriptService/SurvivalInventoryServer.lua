local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local package = ReplicatedStorage:WaitForChild("SurvivalUI")
local Items = require(package:WaitForChild("Items"))
local remote = package:FindFirstChild("InventoryAction") or Instance.new("RemoteFunction")
remote.Name = "InventoryAction"
remote.Parent = package
local notice = package:FindFirstChild("InventoryNotice") or Instance.new("RemoteEvent")
notice.Name = "InventoryNotice"
notice.Parent = package
local hooks = ServerStorage:WaitForChild("MenuServerHooks")
local cache = ServerStorage:FindFirstChild("HeldPickups") or Instance.new("Folder")
cache.Name = "HeldPickups"
cache.Parent = ServerStorage
local TAG = "SlendrinaPickup"
local held = {}
local dropping = {}
local nextUid = 0
local lastCall = {}

local function inventoryOf(player)
	return player:FindFirstChild("SurvivalInventory")
end

local function playing(player)
	return player:GetAttribute("GameStarted") == true and player:GetAttribute("RoundStatus") == "Playing"
end

local function occupied(inv, ignore)
	local grid = {}
	for _, entry in inv:GetChildren() do
		if entry ~= ignore then
			local def = Items.Get(entry.Value)
			local x, y = entry:GetAttribute("X"), entry:GetAttribute("Y")
			if def and x and y then
				local w, h = Items.Footprint(def, entry:GetAttribute("Rot") or 0)
				for i = x, x + w - 1 do
					for j = y, y + h - 1 do
						grid[i .. "," .. j] = true
					end
				end
			end
		end
	end
	return grid
end

local function fits(inv, def, x, y, rot, ignore)
	local w, h = Items.Footprint(def, rot)
	if x < 1 or y < 1 or x + w - 1 > Items.GridW or y + h - 1 > Items.GridH then
		return false
	end
	local grid = occupied(inv, ignore)
	for i = x, x + w - 1 do
		for j = y, y + h - 1 do
			if grid[i .. "," .. j] then
				return false
			end
		end
	end
	return true
end

local function findSpot(inv, def)
	for _, rot in { 0, 1 } do
		for y = 1, Items.GridH do
			for x = 1, Items.GridW do
				if fits(inv, def, x, y, rot) then
					return x, y, rot
				end
			end
		end
	end
	return nil
end

local function updateKeys(player)
	local inv = inventoryOf(player)
	if not inv then
		return
	end
	local count = 0
	for _, entry in inv:GetChildren() do
		if entry:GetAttribute("PickupKind") == "Key" then
			count += 1
		end
	end
	player:SetAttribute("KeysCollected", count)
end

local function pickup(player, obj)
	if not playing(player) or not obj.Parent or obj:IsDescendantOf(cache) then
		return
	end
	local def = Items.Get(obj:GetAttribute("ItemId"))
	local inv = inventoryOf(player)
	if not def or not inv then
		return
	end
	local x, y, rot = findSpot(inv, def)
	if not x then
		notice:FireClient(player, "No room in your case for the " .. def.Name .. ". Organise or drop something.")
		return
	end
	nextUid += 1
	local uid = "I" .. nextUid
	held[uid] = { object = obj, parent = obj.Parent, pivot = obj:GetPivot(), owner = player }
	obj.Parent = cache
	local entry = Instance.new("StringValue")
	entry.Name = uid
	entry.Value = def.Id
	entry:SetAttribute("X", x)
	entry:SetAttribute("Y", y)
	entry:SetAttribute("Rot", rot)
	entry:SetAttribute("PickupKind", def.Kind)
	entry.Parent = inv
	updateKeys(player)
	notice:FireClient(player, "Picked up " .. def.Name .. ".")
end

local function setupPickup(obj)
	local def = Items.Get(obj:GetAttribute("ItemId"))
	if not def then
		warn("SlendrinaPickup without a valid ItemId: " .. obj:GetFullName())
		return
	end
	local part = obj:IsA("BasePart") and obj or (obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)))
	if not part then
		return
	end
	local prompt = part:FindFirstChild("PickupPrompt") or Instance.new("ProximityPrompt")
	prompt.Name = "PickupPrompt"
	prompt.ActionText = "Pick up"
	prompt.ObjectText = def.Name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 7
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt:SetAttribute("SketchInteraction", true)
	prompt:SetAttribute("PickupIcon", package:GetAttribute(def.Icon or "") or "")
	local target = prompt:FindFirstChild("InteractionTarget") or Instance.new("ObjectValue")
	target.Name = "InteractionTarget"
	target.Value = obj
	target.Parent = prompt
	prompt.Parent = part
	if not prompt:GetAttribute("Wired") then
		prompt:SetAttribute("Wired", true)
		prompt.Triggered:Connect(function(player)
			pickup(player, obj)
		end)
	end
end

for _, obj in CollectionService:GetTagged(TAG) do
	setupPickup(obj)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(setupPickup)

local function restore(uid)
	local info = held[uid]
	if not info then
		return
	end
	held[uid] = nil
	if info.object.Parent == cache then
		info.object.Parent = info.parent
		info.object:PivotTo(info.pivot)
	end
end

local function watch(player)
	local inv = player:WaitForChild("SurvivalInventory", 30)
	if not inv then
		return
	end
	inv.ChildRemoved:Connect(function(entry)
		if not dropping[entry] then
			restore(entry.Name)
		end
		dropping[entry] = nil
		updateKeys(player)
	end)
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	task.spawn(watch, player)
end
Players.PlayerRemoving:Connect(function(player)
	lastCall[player] = nil
	for uid, info in held do
		if info.owner == player then
			restore(uid)
		end
	end
end)

local actions = {}
function actions.Move(player, inv, entry, x, y, rot)
	local def = Items.Get(entry.Value)
	if typeof(x) ~= "number" or typeof(y) ~= "number" or (rot ~= 0 and rot ~= 1) then
		return false
	end
	x, y = math.floor(x), math.floor(y)
	if not fits(inv, def, x, y, rot, entry) then
		return false, "It doesn't fit there."
	end
	entry:SetAttribute("X", x)
	entry:SetAttribute("Y", y)
	entry:SetAttribute("Rot", rot)
	return true
end
function actions.Drop(player, inv, entry)
	local info = held[entry.Name]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	held[entry.Name] = nil
	dropping[entry] = true
	entry:Destroy()
	if info and info.object.Parent == cache then
		info.object.Parent = info.parent
		if root then
			info.object:PivotTo(CFrame.new(root.Position + root.CFrame.LookVector * 2 - Vector3.new(0, 2.6, 0)))
		else
			info.object:PivotTo(info.pivot)
		end
	end
	return true
end
function actions.Use(player, inv, entry)
	local def = Items.Get(entry.Value)
	if not def.Use then
		return false, "You can't use that here."
	end
	if def.Use == "Heal" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health >= hum.MaxHealth then
			return false, "You don't need that right now."
		end
		hum.Health = math.min(hum.MaxHealth, hum.Health + def.Amount)
	elseif def.Use == "Torch" then
		local hook = hooks:FindFirstChild("AddTorchPower")
		if not hook or not hook:Invoke(player, def.Amount) then
			return false, "Your torch is already full."
		end
	end
	local info = held[entry.Name]
	held[entry.Name] = nil
	dropping[entry] = true
	entry:Destroy()
	if info then
		info.object:Destroy()
	end
	return true, "Used " .. def.Name .. "."
end

remote.OnServerInvoke = function(player, action, uid, ...)
	if type(action) ~= "string" or not actions[action] or type(uid) ~= "string" then
		return false
	end
	if not playing(player) or player:GetAttribute("GamePaused") then
		return false, "Not right now."
	end
	if os.clock() - (lastCall[player] or 0) < 0.12 then
		return false
	end
	lastCall[player] = os.clock()
	local inv = inventoryOf(player)
	local entry = inv and inv:FindFirstChild(uid)
	if not entry or not Items.Get(entry.Value) then
		return false
	end
	return actions[action](player, inv, entry, ...)
end
