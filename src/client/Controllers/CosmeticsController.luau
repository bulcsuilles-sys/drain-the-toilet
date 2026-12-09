--!strict
-- Looks that need to move every frame or live on the client:
--   * Rainbow skin plungers cycle through colours
--   * Party theme disco lights sweep around
--   * VIP players get a gold [VIP] tag and their title in chat

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shop = require(ReplicatedStorage.Shared.Shop)

local CosmeticsController = {}

local rainbowCups: { [BasePart]: boolean } = {}
local discoLamps: { [BasePart]: CFrame } = {}

local function track(d: Instance)
	if d:IsA("BasePart") then
		if d:GetAttribute("Rainbow") then
			rainbowCups[d] = true
		end
		if d:GetAttribute("Disco") then
			discoLamps[d] = d.CFrame
		end
	end
end

local function hex(c: Color3): string
	return c:ToHex()
end

function CosmeticsController.Start()
	for _, d in workspace:GetDescendants() do
		track(d)
	end
	workspace.DescendantAdded:Connect(function(d)
		task.defer(track, d)
	end)
	workspace.DescendantRemoving:Connect(function(d)
		if d:IsA("BasePart") then
			rainbowCups[d] = nil
			discoLamps[d] = nil
		end
	end)

	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for cup in rainbowCups do
			cup.Color = Color3.fromHSV((t * 0.25) % 1, 0.8, 1)
		end
		for lamp, base in discoLamps do
			local i = (lamp:GetAttribute("Disco") :: number?) or 1
			-- Sweep each light around its aim point.
			lamp.CFrame = base * CFrame.Angles(math.sin(t * 0.9 + i) * 0.35, math.cos(t * 0.7 + i * 2) * 0.5, 0)
		end
	end)

	-- Chat tags: [VIP] in gold, plus the player's title.
	TextChatService.OnIncomingMessage = function(message: TextChatMessage)
		local props = Instance.new("TextChatMessageProperties")
		local source = message.TextSource
		local sender = source and Players:GetPlayerByUserId(source.UserId)
		if sender then
			local prefix = ""
			if sender:GetAttribute("IsVIP") then
				prefix ..= `<font color="#{hex(Shop.VIPColor)}">[VIP]</font> `
			end
			local title = sender:GetAttribute("Title")
			if type(title) == "string" and title ~= "" then
				prefix ..= `<font color="#96E6FF">[{title}]</font> `
			end
			if prefix ~= "" then
				props.PrefixText = prefix .. message.PrefixText
			end
		end
		return props
	end
end

return CosmeticsController
