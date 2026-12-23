local CollectionService = game:GetService("CollectionService")

local constants = require("@root/constants")

local function embedFlipbookRuntime(target: Instance): Instance
	local pluginRoot =
		assert(script:FindFirstAncestor("Flipbook"), `attempt to embed failed (could not find a "Flipbook" ancestor)`)

	local existing = CollectionService:GetTagged(constants.FLIPBOOK_RUNTIME_TAG)
	if #existing > 0 then
		for _, instance in existing do
			instance:Destroy()
		end
	end

	--[[
		Cloning the running Flipbook build embeds whichever channel is active.
		Most users run production builds, so reusing the installed copy avoids a
		network download and deserialization step.
	]]
	local embeddedFlipbook = pluginRoot:Clone()

	CollectionService:AddTag(embeddedFlipbook, constants.FLIPBOOK_RUNTIME_TAG)

	embeddedFlipbook.Parent = target

	return embeddedFlipbook
end

return embedFlipbookRuntime
