-- ShopClient: new shop UI (replaces the old "Ye Olde Shoppe" LocalScript in this copy).
-- Opened by ReplicatedStorage.OpenShop (BindableEvent, fired by MainMenuClient) or _G.OpenYeOldeShoppe().
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Config = require(ReplicatedStorage:WaitForChild("ShopConfig"))

local okMenu, MenuConfig = pcall(function() return require(ReplicatedStorage:WaitForChild("SlendrinaMenu", 5):WaitForChild("Config", 5)) end)
local SERIF = (okMenu and MenuConfig and MenuConfig.Font) or Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
local BODY = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium)
local TITLE_FONT = Font.fromEnum(Enum.Font.Antique)

local CREAM = Color3.fromRGB(238, 236, 232)
local GREY = Color3.fromRGB(150, 148, 156)
local RED = Color3.fromRGB(168, 62, 70)
local GOLD = Color3.fromRGB(255, 193, 39)
local INK = Color3.fromRGB(10, 10, 13)
local CARD = Color3.fromRGB(15, 15, 19)
local STROKE = Color3.fromRGB(94, 62, 66)

local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	o.Parent = parent
	return o
end
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function asset(key) return Config.Assets[key] or "" end

-- clean up any previous instance (e.g. script re-run)
local old = playerGui:FindFirstChild("SlendrinaShop") if old then old:Destroy() end
local oldBlur = Lighting:FindFirstChild("SlendrinaShopBlur") if oldBlur then oldBlur:Destroy() end

local blur = make("BlurEffect", Lighting, { Name = "SlendrinaShopBlur", Size = 0 })
local gui = make("ScreenGui", playerGui, { Name = "SlendrinaShop", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5000, Enabled = false })

local dim = make("Frame", gui, { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Active = true })

-- main window (fixed design size 980x600, scaled with UIScale)
local window = make("ImageLabel", gui, { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(980, 600), BackgroundColor3 = INK, BackgroundTransparency = 0, BorderSizePixel = 0, Image = asset("Panel"), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0 })
make("UICorner", window, { CornerRadius = UDim.new(0, 10) })
local windowStroke = make("UIStroke", window, { Color = Color3.fromRGB(150, 148, 156), Thickness = 1, Transparency = 0.45 })
local scale = make("UIScale", window, { Scale = 1 })
local fitScale = 1
local function updateScale()
	local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	fitScale = math.clamp(math.min(vp.X / 1100, vp.Y / 700), 0.45, 1.4)
	if gui.Enabled then scale.Scale = fitScale end
end
updateScale()
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale) end

-- header
local title = make("TextLabel", window, { Name = "Title", Text = string.upper(Config.Title), FontFace = TITLE_FONT, TextSize = 46, TextColor3 = CREAM, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 50) })
make("UIStroke", title, { Color = Color3.new(0, 0, 0), Thickness = 2, Transparency = 0.3 })
make("TextLabel", window, { Name = "Subtitle", Text = Config.Subtitle, FontFace = SERIF, TextSize = 16, TextColor3 = GREY, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 76), Size = UDim2.new(1, 0, 0, 22) })
local rule = make("Frame", window, { Name = "Rule", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 106), Size = UDim2.fromOffset(560, 2), BackgroundColor3 = CREAM, BackgroundTransparency = 0.6, BorderSizePixel = 0 })
make("UICorner", rule, { CornerRadius = UDim.new(1, 0) })

-- close button
local close = make("TextButton", window, { Name = "CloseButton", Text = "X", FontFace = TITLE_FONT, TextSize = 30, TextColor3 = CREAM, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 22), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = Color3.fromRGB(20, 19, 23), BackgroundTransparency = 0.15, ZIndex = 5 })
make("UICorner", close, { CornerRadius = UDim.new(1, 0) })
local closeStroke = make("UIStroke", close, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.fromRGB(100, 83, 84), Thickness = 1, Transparency = 0.45 })

-- coin balance placeholder (top-left)
local wallet = make("Frame", window, { Name = "Wallet", Position = UDim2.fromOffset(26, 26), Size = UDim2.fromOffset(150, 40), BackgroundColor3 = Color3.fromRGB(20, 19, 23), BackgroundTransparency = 0.2 })
make("UICorner", wallet, { CornerRadius = UDim.new(1, 0) })
make("UIStroke", wallet, { Color = STROKE, Thickness = 1, Transparency = 0.3 })
make("ImageLabel", wallet, { Name = "Coin", Image = asset("Coin"), BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(32, 32) })
local walletText = make("TextLabel", wallet, { Name = "Amount", Text = "--", FontFace = SERIF, TextSize = 18, TextColor3 = GOLD, BackgroundTransparency = 1, Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -54, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
local function refreshWallet()
	local ls = player:FindFirstChild("leaderstats")
	local coins = ls and (ls:FindFirstChild("Coins") or ls:FindFirstChild("Gold"))
	walletText.Text = coins and tostring(coins.Value) or "--"
end

-- tabs
local tabBar = make("Frame", window, { Name = "Tabs", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 122), Size = UDim2.fromOffset(720, 46), BackgroundTransparency = 1 })
make("UIListLayout", tabBar, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder })

-- item grid
local grid = make("ScrollingFrame", window, { Name = "Items", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 184), Size = UDim2.fromOffset(900, 384), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, ScrollBarImageColor3 = RED, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y })
make("UIGridLayout", grid, { CellSize = UDim2.fromOffset(200, 370), CellPadding = UDim2.fromOffset(20, 16), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
make("UIPadding", grid, { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) })

-- toast
local toastFrame = make("Frame", gui, { Name = "Toast", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 80), Size = UDim2.fromOffset(460, 52), BackgroundColor3 = CARD, BackgroundTransparency = 0.05, ZIndex = 20, Visible = false })
make("UICorner", toastFrame, { CornerRadius = UDim.new(0, 10) })
make("UIStroke", toastFrame, { Color = RED, Thickness = 1, Transparency = 0.2 })
local toastText = make("TextLabel", toastFrame, { Name = "Text", Text = "", FontFace = SERIF, TextSize = 18, TextColor3 = CREAM, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 21, TextWrapped = true })
local toastToken = 0
local function toast(msg)
	toastToken += 1
	local my = toastToken
	toastText.Text = msg
	toastFrame.Visible = true
	toastFrame.Position = UDim2.new(0.5, 0, 1, 80)
	tween(toastFrame, 0.35, { Position = UDim2.new(0.5, 0, 1, -40) }, Enum.EasingStyle.Back)
	task.delay(2.6, function()
		if my ~= toastToken then return end
		local tw = tween(toastFrame, 0.3, { Position = UDim2.new(0.5, 0, 1, 80) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tw.Completed:Wait()
		if my == toastToken then toastFrame.Visible = false end
	end)
end

-- hover / press feedback helper
local function addFeedback(button, target, stroke, hoverColor, baseColor)
	local s = target:FindFirstChildOfClass("UIScale") or make("UIScale", target, { Scale = 1 })
	button.MouseEnter:Connect(function()
		tween(s, 0.15, { Scale = 1.04 })
		if stroke then tween(stroke, 0.15, { Color = hoverColor, Transparency = 0 }) end
	end)
	button.MouseLeave:Connect(function()
		tween(s, 0.15, { Scale = 1 })
		if stroke then tween(stroke, 0.15, { Color = baseColor, Transparency = 0.3 }) end
	end)
	button.MouseButton1Down:Connect(function() tween(s, 0.08, { Scale = 0.96 }) end)
	button.MouseButton1Up:Connect(function() tween(s, 0.12, { Scale = 1.04 }, Enum.EasingStyle.Back) end)
end

-- purchasing
local function isPurchasable(item) return type(item.ProductId) == "number" and item.ProductId > 0 end
local function priceText(item)
	if item.PriceLabel then return item.PriceLabel end
	if not isPurchasable(item) then return Config.ComingSoonText end
	return tostring(item.Price or "?")
end
local function buy(item)
	if not isPurchasable(item) then
		toast(item.Name .. " is coming soon. Check back later!")
		return
	end
	local ok, err = pcall(function()
		if item.Kind == "GamePass" then
			MarketplaceService:PromptGamePassPurchase(player, item.ProductId)
		else
			MarketplaceService:PromptProductPurchase(player, item.ProductId)
		end
	end)
	if not ok then warn("[Shop] purchase prompt failed:", err) toast("The shop is closed right now. Try again soon.") end
end
MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, purchased)
	if userId == player.UserId and purchased then toast("Thank you. She has noticed your offering...") end
end)
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, passId, purchased)
	if plr == player and purchased then toast("Thank you. She has noticed your offering...") end
end)

-- cards
local function createCard(item, order)
	local card = make("ImageLabel", grid, { Name = item.Id, LayoutOrder = order, Image = asset("Card"), ScaleType = Enum.ScaleType.Stretch, BackgroundColor3 = CARD, BackgroundTransparency = 0, BorderSizePixel = 0 })
	make("UICorner", card, { CornerRadius = UDim.new(0, 8) })
	local stroke = make("UIStroke", card, { Color = STROKE, Thickness = 1, Transparency = 0.3 })
	local hit = make("TextButton", card, { Name = "Hit", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1 })
	make("ImageLabel", card, { Name = "Icon", Image = asset(item.Icon), BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.fromOffset(150, 150), ScaleType = Enum.ScaleType.Fit, ZIndex = 2 })
	make("TextLabel", card, { Name = "ItemName", Text = item.Name, FontFace = SERIF, TextSize = 19, TextColor3 = CREAM, BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 180), Size = UDim2.new(1, -24, 0, 26), TextWrapped = true, ZIndex = 2 })
	make("TextLabel", card, { Name = "Description", Text = item.Description or "", FontFace = BODY, TextSize = 13, TextColor3 = GREY, BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 208), Size = UDim2.new(1, -32, 0, 40), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 2 })
	local priceRow = make("Frame", card, { Name = "Price", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 254), Size = UDim2.fromOffset(170, 30), ZIndex = 2 })
	make("UIListLayout", priceRow, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6) })
	if isPurchasable(item) then
		make("ImageLabel", priceRow, { Name = "Coin", Image = asset("Coin"), BackgroundTransparency = 1, Size = UDim2.fromOffset(24, 24), ZIndex = 2 })
	end
	make("TextLabel", priceRow, { Name = "PriceText", Text = priceText(item), FontFace = SERIF, TextSize = 17, TextColor3 = isPurchasable(item) and GOLD or Color3.fromRGB(205, 160, 160), BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30), ZIndex = 2 })
	local buyBtn = make("ImageButton", card, { Name = "BuyButton", Image = asset("Button"), ScaleType = Enum.ScaleType.Stretch, AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(122, 42, 49), BackgroundTransparency = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(150, 50), ZIndex = 3 })
	make("UICorner", buyBtn, { CornerRadius = UDim.new(0, 6) })
	local buyStroke = make("UIStroke", buyBtn, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.fromRGB(231, 223, 209), Thickness = 1, Transparency = 0.3 })
	make("TextLabel", buyBtn, { Name = "Label", Text = isPurchasable(item) and "BUY" or "PREVIEW", FontFace = TITLE_FONT, TextSize = 24, TextColor3 = CREAM, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4 })
	addFeedback(hit, card, stroke, RED, STROKE)
	addFeedback(buyBtn, buyBtn, buyStroke, GOLD, Color3.fromRGB(231, 223, 209))
	buyBtn.Activated:Connect(function() buy(item) end)
	return card
end

local tabs = {}
local currentCategory
local function showCategory(catId)
	currentCategory = catId
	for _, c in ipairs(grid:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	local n = 0
	for _, item in ipairs(Config.Items) do
		if item.Category == catId then
			n += 1
			local card = createCard(item, n)
			-- staggered fade-in
			card.ImageTransparency = 1
			task.delay(n * 0.05, function() if card.Parent then tween(card, 0.25, { ImageTransparency = 0 }) end end)
		end
	end
	for id, t in pairs(tabs) do
		local active = id == catId
		tween(t.Button, 0.15, { BackgroundColor3 = active and Color3.fromRGB(58, 24, 29) or Color3.fromRGB(20, 19, 23) })
		tween(t.Stroke, 0.15, { Color = active and RED or STROKE, Transparency = active and 0 or 0.3 })
		tween(t.Label, 0.15, { TextColor3 = active and CREAM or GREY })
	end
end

for i, cat in ipairs(Config.Categories) do
	local b = make("TextButton", tabBar, { Name = cat.Id .. "Tab", LayoutOrder = i, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(160, 44), BackgroundColor3 = Color3.fromRGB(20, 19, 23), BackgroundTransparency = 0.1 })
	make("UICorner", b, { CornerRadius = UDim.new(1, 0) })
	local st = make("UIStroke", b, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = STROKE, Thickness = 1, Transparency = 0.3 })
	make("ImageLabel", b, { Name = "Icon", Image = asset(cat.Icon), BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 5), Size = UDim2.fromOffset(34, 34) })
	local lbl = make("TextLabel", b, { Name = "Label", Text = cat.Name, FontFace = SERIF, TextSize = 17, TextColor3 = GREY, BackgroundTransparency = 1, Position = UDim2.fromOffset(48, 0), Size = UDim2.new(1, -58, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
	tabs[cat.Id] = { Button = b, Stroke = st, Label = lbl }
	addFeedback(b, b, nil)
	b.MouseEnter:Connect(function() if currentCategory ~= cat.Id then tween(lbl, 0.15, { TextColor3 = Color3.fromRGB(235, 170, 170) }) end end)
	b.MouseLeave:Connect(function() if currentCategory ~= cat.Id then tween(lbl, 0.15, { TextColor3 = GREY }) end end)
	b.Activated:Connect(function() if currentCategory ~= cat.Id then showCategory(cat.Id) end end)
end

-- open / close
local isOpen = false
local busy = false
local function openShop()
	if isOpen then return end
	isOpen = true
	refreshWallet()
	if not currentCategory then showCategory(Config.Categories[1].Id) end
	gui.Enabled = true
	scale.Scale = fitScale * 0.85
	window.ImageTransparency = 1
	window.BackgroundTransparency = 1
	window.Position = UDim2.fromScale(0.5, 0.54)
	tween(dim, 0.3, { BackgroundTransparency = 0.45 })
	tween(blur, 0.4, { Size = 20 })
	tween(scale, 0.4, { Scale = fitScale }, Enum.EasingStyle.Back)
	tween(window, 0.35, { ImageTransparency = 0, BackgroundTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) })
end
local function closeShop()
	if not isOpen or busy then return end
	isOpen = false
	busy = true
	tween(dim, 0.25, { BackgroundTransparency = 1 })
	tween(blur, 0.3, { Size = 0 })
	tween(scale, 0.25, { Scale = fitScale * 0.85 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local tw = tween(window, 0.25, { ImageTransparency = 1, BackgroundTransparency = 1, Position = UDim2.fromScale(0.5, 0.54) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tw.Completed:Once(function()
		busy = false
		if not isOpen then gui.Enabled = false end
	end)
end

close.MouseEnter:Connect(function() tween(closeStroke, 0.15, { Color = RED, Transparency = 0 }) tween(close, 0.15, { TextColor3 = Color3.fromRGB(235, 170, 170) }) end)
close.MouseLeave:Connect(function() tween(closeStroke, 0.15, { Color = Color3.fromRGB(100, 83, 84), Transparency = 0.45 }) tween(close, 0.15, { TextColor3 = CREAM }) end)
close.Activated:Connect(closeShop)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not isOpen then return end
	-- Esc is usually consumed by the Roblox menu, so also accept Backspace / gamepad B
	if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB or (input.KeyCode == Enum.KeyCode.Backspace and not gameProcessed) then
		closeShop()
	end
end)

local openEvent = ReplicatedStorage:FindFirstChild("OpenShop")
if not openEvent then
	openEvent = Instance.new("BindableEvent")
	openEvent.Name = "OpenShop"
	openEvent.Parent = ReplicatedStorage
end
openEvent.Event:Connect(openShop)
local closeEvent = ReplicatedStorage:FindFirstChild("CloseShop") or make("BindableEvent", ReplicatedStorage, { Name = "CloseShop" })
closeEvent.Event:Connect(closeShop)

_G.OpenYeOldeShoppe = openShop
_G.CloseYeOldeShoppe = closeShop
print("[Shop] SlendrinaShop ready")
