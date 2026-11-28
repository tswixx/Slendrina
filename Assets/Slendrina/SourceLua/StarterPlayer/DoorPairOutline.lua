-- Double doors are two separate models, and the interaction system only
-- outlines the one prompt you are aimed at. This mirrors that outline onto the
-- other leaf and copies its fade exactly, so a double door lights up as one.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui")

local mirrors = {}

local function findSource(target)
	for _, h in ipairs(gui:GetDescendants()) do
		if h:IsA("Highlight") and h.Name == "InteractionOutline" and h.Adornee == target then
			return h
		end
	end
	return nil
end

ProximityPromptService.PromptShown:Connect(function(prompt)
	if mirrors[prompt] then return end
	local link = prompt:FindFirstChild("DoorPartner")
	local partner = link and link.Value
	if not partner then return end

	local h = Instance.new("Highlight")
	h.Name = "InteractionOutlineMirror"
	h.Adornee = partner
	h.FillTransparency = 1
	h.OutlineColor = Color3.new(1, 1, 1)
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Enabled = false
	h.Parent = gui

	mirrors[prompt] = { highlight = h, source = nil }
end)

ProximityPromptService.PromptHidden:Connect(function(prompt)
	local m = mirrors[prompt]
	if m then
		m.highlight:Destroy()
		mirrors[prompt] = nil
	end
end)

RunService.RenderStepped:Connect(function()
	for prompt, m in pairs(mirrors) do
		if not prompt.Parent or not m.highlight.Parent then
			m.highlight:Destroy()
			mirrors[prompt] = nil
		else
			-- look the real outline up once, then just follow its fade
			if not m.source or not m.source.Parent then
				local ref = prompt:FindFirstChild("InteractionTarget")
				m.source = ref and ref.Value and findSource(ref.Value) or nil
			end
			local src = m.source
			if src then
				m.highlight.Enabled = src.Enabled
				m.highlight.FillColor = src.FillColor
				m.highlight.FillTransparency = src.FillTransparency
				m.highlight.OutlineTransparency = src.OutlineTransparency
			end
		end
	end
end)
