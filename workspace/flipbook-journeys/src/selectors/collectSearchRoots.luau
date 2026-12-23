local virtualCursor = require("@root/input/virtualCursor")

--[[
	Collects the root instances a journey should query when running against a
	mounted Story. Returns an empty list when `storyContainer` is nil.

	Otherwise returns `storyContainer` followed by each direct child of the
	host containers passed in `...` (such as a plugin widget or Foundation's
	overlay host) that is not `storyContainer`, not an ancestor of
	`storyContainer`, and not the virtual cursor overlay. Skipping ancestors
	excludes the app chrome tree that wraps the preview, while keeping
	portals and overlays mounted beside it.
]]
local function collectSearchRoots(storyContainer: Instance?, ...: Instance?): { Instance }
	local roots: { Instance } = {}
	local seen: { [Instance]: boolean } = {}

	local function addRoot(candidate: Instance)
		if not seen[candidate] then
			seen[candidate] = true
			table.insert(roots, candidate)
		end
	end

	if storyContainer then
		addRoot(storyContainer)

		local seenHosts: { [Instance]: boolean } = {}
		for index = 1, select("#", ...) do
			local host = select(index, ...)
			if not host or seenHosts[host] then
				continue
			end
			seenHosts[host] = true

			for _, child in host:GetChildren() do
				if
					child ~= storyContainer
					and child.Name ~= virtualCursor.OVERLAY_NAME
					and not storyContainer:IsDescendantOf(child)
				then
					addRoot(child)
				end
			end
		end
	end

	return roots
end

return collectSearchRoots
