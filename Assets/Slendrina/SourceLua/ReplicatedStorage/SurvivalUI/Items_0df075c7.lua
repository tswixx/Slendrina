local Items = {}
Items.GridW = 6
Items.GridH = 4
Items.List = {
	Key = {
		Id = "Key",
		Name = "Old Key",
		Description = "A heavy iron key. It opens something in this house.",
		W = 1,
		H = 2,
		Kind = "Key",
		Icon = "KeysImage",
	},
	Battery = {
		Id = "Battery",
		Name = "Torch Battery",
		Description = "Restores 35% of your torch power.",
		W = 1,
		H = 1,
		Kind = "Consumable",
		Use = "Torch",
		Amount = 35,
		Icon = "TorchImage",
	},
	Medicine = {
		Id = "Medicine",
		Name = "Medicine",
		Description = "Bitter, but it works. Restores 40 health.",
		W = 2,
		H = 1,
		Kind = "Consumable",
		Use = "Heal",
		Amount = 40,
		Icon = "HealthImage",
	},
}
function Items.Get(id)
	return Items.List[id]
end
function Items.Footprint(def, rot)
	if rot == 1 then
		return def.H, def.W
	end
	return def.W, def.H
end
return Items
