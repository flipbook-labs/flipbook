local types = require("@root/types")

type TargetSelector = types.TargetSelector

local function isShown(instance: GuiObject): boolean
	local current: Instance? = instance
	while current and current:IsA("GuiObject") do
		if not current.Visible then
			return false
		end
		current = current.Parent
	end
	return true
end

--[[
	Finds all visible GuiObjects under `root` matching `selector`, following
	visible-first priority (placeholder, visible text, visible image), with
	Foundation's `data-testid` tag supported as an escape hatch.
]]
local function findMatchingElements(root: Instance, selector: TargetSelector): { GuiObject }
	local matches: { GuiObject } = {}

	for _, descendant in root:GetDescendants() do
		if not descendant:IsA("GuiObject") or not isShown(descendant) then
			continue
		end

		if selector.placeholder then
			if descendant:IsA("TextBox") and descendant.PlaceholderText == selector.placeholder then
				table.insert(matches, descendant)
			end
		elseif selector.text then
			if selector.className and not descendant:IsA(selector.className) then
				continue
			end
			if (descendant:IsA("TextLabel") or descendant:IsA("TextButton")) and descendant.Text == selector.text then
				table.insert(matches, descendant)
			end
		elseif selector.image then
			if
				(descendant:IsA("ImageLabel") or descendant:IsA("ImageButton"))
				and descendant.Image == selector.image
			then
				table.insert(matches, descendant)
			end
		elseif selector.testId then
			if descendant:HasTag(`data-testid={selector.testId}`) then
				table.insert(matches, descendant)
			end
		end
	end

	return matches
end

return findMatchingElements
