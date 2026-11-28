-- ShopConfig: data for the shop UI (ShopClient).
-- To make an item purchasable, set Kind = "Product" (Developer Product) or "GamePass"
-- and put its real numeric id in ProductId. While ProductId is 0 the Buy button shows a
-- "coming soon" message instead of prompting a purchase.
-- NOTE: Developer Products also need a server-side MarketplaceService.ProcessReceipt
-- handler that grants the item; that is not built yet.
local ShopConfig = {}

ShopConfig.Title = "Ye Olde Shoppe"
ShopConfig.Subtitle = "Trinkets for the brave. Or the foolish."
ShopConfig.ComingSoonText = "Coming soon"

ShopConfig.Assets = {
	Panel = "rbxassetid://107569966604558",
	Card = "rbxassetid://131915084456362",
	Button = "rbxassetid://129500381020037",
	Coin = "rbxassetid://135819746806691",
	Masks = "rbxassetid://130236190587455",
	Clothing = "rbxassetid://125570058428754",
	Abilities = "rbxassetid://72852143199848",
}

-- Tabs shown along the top, in order. Icon = key in ShopConfig.Assets.
ShopConfig.Categories = {
	{ Id = "Masks", Name = "Masks", Icon = "Masks" },
	{ Id = "Clothing", Name = "Clothing", Icon = "Clothing" },
	{ Id = "Abilities", Name = "Abilities", Icon = "Abilities" },
	{ Id = "Coins", Name = "Coins", Icon = "Coin" },
}

-- Items. Price = number shown next to the coin (Robux) once ProductId is set.
-- PriceLabel overrides the price text (e.g. "Coming soon").
ShopConfig.Items = {
	{ Id = "PorcelainMask", Category = "Masks", Name = "Porcelain Mask", Description = "Cracked, cold, and staring back.", Icon = "Masks", Kind = "Product", ProductId = 0, Price = 75 },
	{ Id = "WeepingMask", Category = "Masks", Name = "Weeping Mask", Description = "It cries when she is near.", Icon = "Masks", Kind = "Product", ProductId = 0, Price = 120 },
	{ Id = "MourningDress", Category = "Clothing", Name = "Mourning Dress", Description = "Tattered lace from the old manor.", Icon = "Clothing", Kind = "Product", ProductId = 0, Price = 150 },
	{ Id = "UndertakerCoat", Category = "Clothing", Name = "Undertaker's Coat", Description = "Smells of soil and candle wax.", Icon = "Clothing", Kind = "Product", ProductId = 0, Price = 150 },
	{ Id = "WatchfulCandle", Category = "Abilities", Name = "Watchful Candle", Description = "Briefly reveals where she lurks.", Icon = "Abilities", Kind = "GamePass", ProductId = 0, Price = 199 },
	{ Id = "QuietSteps", Category = "Abilities", Name = "Quiet Steps", Description = "Your footsteps fade to a whisper.", Icon = "Abilities", Kind = "GamePass", ProductId = 0, Price = 249 },
	{ Id = "CoinPurse", Category = "Coins", Name = "Pouch of Coins", Description = "100 tarnished coins.", Icon = "Coin", Kind = "Product", ProductId = 0, Price = 25 },
	{ Id = "CoinChest", Category = "Coins", Name = "Chest of Coins", Description = "1,000 tarnished coins.", Icon = "Coin", Kind = "Product", ProductId = 0, Price = 199 },
}

return ShopConfig
