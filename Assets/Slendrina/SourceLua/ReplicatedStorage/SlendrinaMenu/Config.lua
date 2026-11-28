local Config = {}

Config.Images = {
	ModeStory = "rbxassetid://114485192452082",
	ModeOnline = "rbxassetid://78167033247063",
	LogoSlendrina = "rbxassetid://90766722740815",
	LogoOnline = "rbxassetid://132307245696723",
	OverlayMask = "rbxassetid://97421938432335",
	PanelLines = "rbxassetid://120243452745249",
	CardBorder = "rbxassetid://90403978903776",
	CardHouse = "rbxassetid://113514220088257",
	CardHousePrologue = "rbxassetid://139308691518474",
	CardLocked = "rbxassetid://137487306497489",
	BigHouse = "rbxassetid://79659078982483",
	KeyE = "rbxassetid://121433525500931",
	KeyBack = "rbxassetid://121983349005580",
	Scratch = "rbxassetid://75302326609212",
	CardFrame = "rbxassetid://115446138951302",
}

Config.Font = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
Config.White = Color3.fromRGB(238, 236, 232)
Config.Grey = Color3.fromRGB(132, 132, 138)
Config.Red = Color3.fromRGB(168, 62, 70)
Config.Gold = Color3.fromRGB(255, 193, 39)
Config.Navy = Color3.fromRGB(10, 10, 13)
Config.NavyCard = Color3.fromRGB(15, 15, 19)
Config.Glow = Color3.fromRGB(205, 208, 220)

Config.MenuFuzzSoundId = "rbxassetid://126016437647935"
Config.MenuFuzzVolume = 0.22
Config.HouseMusicId = "rbxassetid://79624777609164"
Config.HouseMusicVolume = 0.5

Config.Chapters = {
	{ Id = "House", Name = "House", Subtitle = "House — Prologue", Card = "CardHouse", DetailArt = "CardHousePrologue", Playable = true },
	{ Id = "Chapter2", Name = "???", Locked = true },
	{ Id = "Chapter3", Name = "???", Locked = true },
	{ Id = "Chapter4", Name = "???", Locked = true },
	{ Id = "Chapter5", Name = "???", Locked = true },
	{ Id = "Chapter6", Name = "???", Locked = true },
}

Config.Difficulties = { "Easy", "Medium", "Hard" }
Config.DefaultDifficulty = "Medium"

Config.Offers = {
	{ Name = "Coins", Kind = "Product", Id = 0 },
	{ Name = "Clothing", Kind = "Product", Id = 0 },
	{ Name = "Gamepasses", Kind = "GamePass", Id = 0 },
	{ Name = "Unlock Chapters", Kind = "GamePass", Id = 0 },
}

Config.MaxLobbySize = 4

Config.MenuCameraName = "MenuCamera"

Config.Credits = {
	Developers = {
		{ "@milkmilk_lemonda22", "Owner, Secondary Artist" },
		{ "@MaharshiUltraLegend", "Game Director, Main Artist" },
		{ "@fogtswixx", "Development Overseer, Scripter" },
		{ "@DoodleBug20126", "Animator" },
		{ "@0MrOOF", "Concept Artist" },
	},
	Testers = {
		{ "@VoidTheDemon7021" },
		{ "@|Bowdan|" },
		{ "@467A9" },
		{ "@ItzAidfoplays390" },
		{ "@Hanac360" },
	},
}
return Config
