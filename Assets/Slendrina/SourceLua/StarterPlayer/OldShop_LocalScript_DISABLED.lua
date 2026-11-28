local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local ASSETS = {
	ShopPanel = "rbxassetid://112828476719956",
	Character = "rbxassetid://139546477688621",
	Bell = "rbxassetid://86744806487112",
	MasksIcon = "rbxassetid://96868949962798",
	ClothingIcon = "rbxassetid://92783906883659",
	AbilitiesIcon = "rbxassetid://87884997662856",
}

print("[Shop] Script started")

local function removeOldShopSystem()
	local oldNames = {"Offers", "OldShop", "Shop", "OffersGui", "ShopGui", "Marketplace", "Store"}
	for _, name in ipairs(oldNames) do
		local oldGui = playerGui:FindFirstChild(name)
		if oldGui and oldGui:IsA("ScreenGui") then
			oldGui:Destroy()
			print("[Shop] Removed old system:", name)
		end
	end
end

removeOldShopSystem()

local blur = Instance.new("BlurEffect")
blur.Name = "ShopBlur"
blur.Size = 0
blur.Parent = Lighting

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "YeOldeShoppe"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 5000
screenGui.Enabled = false
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0.65, 0, 0.55, 0)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.BackgroundColor3 = Color3.fromRGB(8, 8, 10)
mainFrame.BackgroundTransparency = 0.15
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui

local aspect = Instance.new("UIAspectRatioConstraint")
aspect.AspectRatio = 1.18
aspect.Parent = mainFrame

local uiScale = Instance.new("UIScale")
uiScale.Scale = 1
uiScale.Parent = mainFrame

local function updateScale()
	local viewport = workspace.CurrentCamera.ViewportSize
	local scale = math.min(viewport.X / 1500, viewport.Y / 850)
	uiScale.Scale = math.clamp(scale, 0.65, 1.55)
end

updateScale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)

local panel = Instance.new("ImageLabel")
panel.Name = "ShopPanel"
panel.Size = UDim2.new(1, 0, 0.85, 0)
panel.Position = UDim2.new(0.5, 0, 0.55, 0)
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.BackgroundTransparency = 1
panel.Image = ASSETS.ShopPanel
panel.ScaleType = Enum.ScaleType.Fit
panel.Parent = mainFrame

local character = Instance.new("ImageLabel")
character.Name = "Character"
character.Size = UDim2.new(0.7, 0, 0.45, 0)
character.Position = UDim2.new(0.5, 0, 0.08, 0)
character.AnchorPoint = Vector2.new(0.5, 0.5)
character.BackgroundTransparency = 1
character.Image = ASSETS.Character
character.ScaleType = Enum.ScaleType.Fit
character.ZIndex = 5
character.Parent = mainFrame



local title = Instance.new("TextLabel")
title.Name = "Title"
title.Size = UDim2.new(0.6, 0, 0.08, 0)
title.Position = UDim2.new(0.5, 0, 0.18, 0)
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.BackgroundTransparency = 1
title.Text = "x ye olde shoppe x"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextScaled = true
title.Font = Enum.Font.Antique
title.TextStrokeTransparency = 0.5
title.ZIndex = 7
title.Parent = panel

local cardsContainer = Instance.new("Frame")
cardsContainer.Name = "Cards"
cardsContainer.Size = UDim2.new(0.9, 0, 0.55, 0)
cardsContainer.Position = UDim2.new(0.5, 0, 0.62, 0)
cardsContainer.AnchorPoint = Vector2.new(0.5, 0.5)
cardsContainer.BackgroundTransparency = 1
cardsContainer.Parent = panel

local function createCategoryCard(name, imageId, position)
	local card = Instance.new("ImageButton")
	card.Name = name .. "Card"
	card.Size = UDim2.new(0.3, 0, 1, 0)
	card.Position = position
	card.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
	card.BackgroundTransparency = 0.3
	card.BorderSizePixel = 0
	card.Image = "rbxassetid://0"
	card.ScaleType = Enum.ScaleType.Fit
	card.Parent = cardsContainer

	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.Size = UDim2.new(0.9, 0, 0.75, 0)
	icon.Position = UDim2.new(0.5, 0, 0.4, 0)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.BackgroundTransparency = 1
	icon.Image = imageId
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Parent = card

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.new(0.9, 0, 0.15, 0)
	label.Position = UDim2.new(0.5, 0, 0.88, 0)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.Text = name
	label.TextColor3 = Color3.fromRGB(220, 220, 220)
	label.TextScaled = true
	label.Font = Enum.Font.Antique
	label.Parent = card

	local line = Instance.new("Frame")
	line.Size = UDim2.new(0.6, 0, 0.02, 0)
	line.Position = UDim2.new(0.5, 0, 0.97, 0)
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.BackgroundColor3 = Color3.fromRGB(200, 200, 200)
	line.BorderSizePixel = 0
	line.Parent = card

	return card
end

local masksCard = createCategoryCard("Masks", ASSETS.MasksIcon, UDim2.new(0.05, 0, 0, 0))
local clothingCard = createCategoryCard("Clothing", ASSETS.ClothingIcon, UDim2.new(0.35, 0, 0, 0))
local abilitiesCard = createCategoryCard("Abilities", ASSETS.AbilitiesIcon, UDim2.new(0.65, 0, 0, 0))

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.Size = UDim2.new(0.08, 0, 0.08, 0)
closeButton.Position = UDim2.new(0.95, 0, 0.05, 0)
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.BackgroundTransparency = 1
closeButton.Text = "X"
closeButton.TextColor3 = Color3.fromRGB(200, 200, 200)
closeButton.TextScaled = true
closeButton.Font = Enum.Font.Antique
closeButton.ZIndex = 10
closeButton.Parent = panel

local isOpen = false
local openTweenInfo = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local closeTweenInfo = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local blurTweenInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function openShop()
	print("[Shop] openShop called")
	if isOpen then 
		print("[Shop] already open")
		return 
	end
	isOpen = true
	screenGui.Enabled = true
	mainFrame.Visible = true

	mainFrame.Size = UDim2.new(0.1, 0, 0.1, 0)

	local sizeTween = TweenService:Create(mainFrame, openTweenInfo, {
		Size = UDim2.new(0.65, 0, 0.55, 0)
	})
	local blurTween = TweenService:Create(blur, blurTweenInfo, {
		Size = 24
	})

	sizeTween:Play()
	blurTween:Play()

	print("[Shop] Tween started, GUI Enabled =", screenGui.Enabled)
end

local function closeShop()
	if not isOpen then return end
	print("[Shop] Closing")
	isOpen = false

	local sizeTween = TweenService:Create(mainFrame, closeTweenInfo, {
		Size = UDim2.new(0.1, 0, 0.1, 0)
	})
	local blurTween = TweenService:Create(blur, blurTweenInfo, {
		Size = 0
	})

	sizeTween:Play()
	blurTween:Play()

	sizeTween.Completed:Connect(function()
		if not isOpen then
			screenGui.Enabled = false
			mainFrame.Size = UDim2.new(0.65, 0, 0.55, 0)
		end
	end)
end

closeButton.MouseButton1Click:Connect(closeShop)

masksCard.MouseButton1Click:Connect(function()
	print("Opened Masks category")
end)

clothingCard.MouseButton1Click:Connect(function()
	print("Opened Clothing category")
end)

abilitiesCard.MouseButton1Click:Connect(function()
	print("Opened Abilities category")
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.Escape and isOpen then
		closeShop()
	end
end)

local openEvent = ReplicatedStorage:FindFirstChild("OpenShop")
if not openEvent then
	openEvent = Instance.new("BindableEvent")
	openEvent.Name = "OpenShop"
	openEvent.Parent = ReplicatedStorage
	print("[Shop] Created OpenShop BindableEvent")
else
	print("[Shop] Found existing OpenShop event")
end

openEvent.Event:Connect(function()
	print("[Shop] OpenShop event received")
	openShop()
end)

_G.OpenYeOldeShoppe = openShop
_G.CloseYeOldeShoppe = closeShop

print("[Shop] Ye Olde Shoppe system loaded and ready.")
print("[Shop] DisplayOrder =", screenGui.DisplayOrder)
