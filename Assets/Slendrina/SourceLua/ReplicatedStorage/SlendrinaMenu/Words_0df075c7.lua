local Words = {}
Words.Atlas = "rbxassetid://88184980235254"
Words.Rects = {
	["chapters"] = {0, 0, 242, 79},
	["server tab"] = {242, 0, 293, 79},
	["offers"] = {535, 0, 172, 79},
	["main menu"] = {707, 0, 304, 79},
	["house — prologue"] = {0, 79, 501, 79},
	["settings"] = {501, 79, 226, 79},
	["story mode"] = {0, 158, 311, 79},
	["online"] = {311, 158, 185, 79},
	["credits"] = {496, 158, 198, 79},
	["developers"] = {694, 158, 297, 79},
	["testers"] = {0, 237, 200, 79},
	["host a server"] = {200, 237, 362, 79},
	["your server"] = {562, 237, 310, 79},
	["select"] = {0, 316, 167, 79},
	["play"] = {167, 316, 123, 79},
	["start"] = {290, 316, 148, 79},
	["pick"] = {438, 316, 125, 79},
	["continue"] = {563, 316, 238, 79},
	["join"] = {801, 316, 123, 79},
	["host"] = {0, 395, 135, 79},
	["buy"] = {135, 395, 113, 79},
	["back"] = {248, 395, 140, 79},
	["leave"] = {388, 395, 166, 79},
	["camera view"] = {554, 395, 356, 79},
	["first person"] = {0, 474, 340, 79},
	["third person"] = {340, 474, 352, 79},
	["sound effects"] = {0, 553, 374, 79},
	["music"] = {374, 553, 164, 79},
	["resume"] = {538, 553, 222, 79},
	["coins"] = {760, 553, 154, 79},
	["clothing"] = {0, 632, 229, 79},
	["gamepasses"] = {229, 632, 327, 79},
	["unlock chapters"] = {556, 632, 435, 79},
	["coming soon"] = {0, 711, 346, 79},
	["inventory"] = {346, 711, 263, 79},
	["move"] = {609, 711, 148, 79},
	["place"] = {757, 711, 154, 79},
	["rotate"] = {0, 790, 188, 79},
	["use"] = {188, 790, 100, 79},
	["drop"] = {288, 790, 143, 79},
	["close"] = {431, 790, 147, 79},
	["old key"] = {578, 790, 215, 79},
	["torch battery"] = {0, 869, 369, 79},
	["medicine"] = {369, 869, 246, 79},
}
local HEIGHT_PER_SIZE = 1.243519
local function key(text)
	text = string.gsub(text, "✓", "")
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	return string.lower(text)
end
function Words.bind(obj)
	if obj:GetAttribute("WordsBound") then
		return
	end
	obj:SetAttribute("WordsBound", true)
	local image = Instance.new("ImageLabel")
	image.Name = "WordImage"
	image.BackgroundTransparency = 1
	image.Image = Words.Atlas
	image.Visible = false
	image.ZIndex = obj.ZIndex
	image.Parent = obj
	local baseAuto = obj.AutomaticSize
	local baseTransparency = obj.TextTransparency
	local function update()
		local rect = Words.Rects[key(obj.Text)]
		if rect and not string.find(Words.Atlas, "__", 1, true) then
			obj.TextTransparency = 1
			image.Visible = true
			image.ImageRectOffset = Vector2.new(rect[1], rect[2])
			image.ImageRectSize = Vector2.new(rect[3], rect[4])
			image.ImageColor3 = obj.TextColor3
			local h = obj.TextSize * HEIGHT_PER_SIZE
			local w = h * rect[3] / rect[4]
			image.Size = UDim2.fromOffset(w, h)
			if baseAuto == Enum.AutomaticSize.X then
				obj.AutomaticSize = Enum.AutomaticSize.None
				obj.Size = UDim2.new(0, w, obj.Size.Y.Scale, obj.Size.Y.Offset)
			end
			local ax = 0.5
			if obj.TextXAlignment == Enum.TextXAlignment.Left then
				ax = 0
			elseif obj.TextXAlignment == Enum.TextXAlignment.Right then
				ax = 1
			end
			image.AnchorPoint = Vector2.new(ax, 0.5)
			image.Position = UDim2.new(ax, 0, 0.5, 0)
		else
			image.Visible = false
			obj.TextTransparency = baseTransparency
			if baseAuto == Enum.AutomaticSize.X then
				obj.AutomaticSize = baseAuto
			end
		end
	end
	obj:GetPropertyChangedSignal("Text"):Connect(update)
	obj:GetPropertyChangedSignal("TextSize"):Connect(update)
	obj:GetPropertyChangedSignal("TextColor3"):Connect(function()
		image.ImageColor3 = obj.TextColor3
	end)
	update()
end
function Words.bindAll(root)
	for _, d in root:GetDescendants() do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			Words.bind(d)
		end
	end
	root.DescendantAdded:Connect(function(d)
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			task.defer(Words.bind, d)
		end
	end)
end
return Words
