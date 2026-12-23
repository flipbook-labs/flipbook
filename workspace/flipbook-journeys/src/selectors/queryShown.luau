--[[
	Element queries powered by Roblox's `Instance:QueryDescendants` selector
	engine, filtered to GuiObjects whose entire ancestor GuiObject chain is
	visible.
]]

local virtualCursor = require("@root/input/virtualCursor")

-- An element counts as shown when it and every GuiObject above it are visible,
-- excluding the runner's own virtual cursor overlay.
local function isShown(instance: GuiObject): boolean
	local current: Instance? = instance
	while current and current:IsA("GuiObject") do
		if current.Name == virtualCursor.OVERLAY_NAME then
			return false
		end
		if not current.Visible then
			return false
		end
		current = current.Parent
	end
	return true
end

-- `QueryDescendants` string literals disallow backslashes and unescaped quotes.
local function canEmbedInSelectorLiteral(value: string): boolean
	return value:find('["\\]') == nil
end

local function queryShown(roots: { Instance }, selector: string): { GuiObject }
	local seen: { [Instance]: boolean } = {}
	local matches: { GuiObject } = {}
	local parentResultsCache: { [Instance]: { Instance } } = {}

	for _, root in roots do
		-- Include `root` itself when it is a GuiObject (for example a TextButton
		-- or TextLabel mounted directly under the host widget as an overlay sibling).
		if root:IsA("GuiObject") and not seen[root] and isShown(root) then
			local parent = root.Parent
			if parent ~= nil then
				local parentMatches = parentResultsCache[parent]
				if parentMatches == nil then
					local okParent, results = pcall(function()
						return parent:QueryDescendants(selector)
					end)
					if not okParent then
						error(`Invalid QueryDescendants selector "{selector}": {results}`, 0)
					end
					parentMatches = results
					parentResultsCache[parent] = parentMatches
				end

				for _, candidate in parentMatches do
					if candidate == root then
						seen[root] = true
						table.insert(matches, root)
						break
					end
				end
			end
		end

		local ok, results = pcall(function()
			return root:QueryDescendants(selector)
		end)
		if not ok then
			error(`Invalid QueryDescendants selector "{selector}": {results}`, 0)
		end

		for _, candidate in results do
			if not seen[candidate] and candidate:IsA("GuiObject") and isShown(candidate) then
				seen[candidate] = true
				table.insert(matches, candidate)
			end
		end
	end

	return matches
end

-- Matches shown TextLabels and TextButtons (or a specific className) with exact
-- `Text`. TextBoxes are excluded by default so user input inside a search field
-- is not confused with displayed UI text.
local function queryShownByText(roots: { Instance }, text: string, className: string?): { GuiObject }
	if canEmbedInSelectorLiteral(text) then
		local selector = if className
			then `{className}[Text = "{text}"]`
			else `TextLabel[Text = "{text}"], TextButton[Text = "{text}"]`
		return queryShown(roots, selector)
	end

	local baseSelector = if className then className else "TextLabel, TextButton"
	local candidates = queryShown(roots, baseSelector)
	local matches: { GuiObject } = {}
	for _, candidate in candidates do
		if
			(candidate:IsA("TextLabel") or candidate:IsA("TextButton") or candidate:IsA("TextBox"))
			and candidate.Text == text
		then
			table.insert(matches, candidate)
		end
	end
	return matches
end

local function queryShownByPlaceholder(roots: { Instance }, placeholder: string): { GuiObject }
	local candidates: { GuiObject }
	if canEmbedInSelectorLiteral(placeholder) then
		candidates = queryShown(roots, `TextBox[PlaceholderText = "{placeholder}"]`)
	else
		candidates = queryShown(roots, "TextBox")
	end

	local matches: { GuiObject } = {}
	for _, candidate in candidates do
		if candidate:IsA("TextBox") and candidate.PlaceholderText == placeholder then
			table.insert(matches, candidate)
		end
	end
	return matches
end

local function describeMatches(matches: { GuiObject }): string
	local paths: { string } = {}
	for _, match in matches do
		table.insert(paths, match:GetFullName())
	end
	return table.concat(paths, "\n")
end

local function describeScreen(roots: { Instance }): string
	local texts: { string } = {}
	for _, guiObject in queryShown(roots, "TextLabel, TextButton, TextBox") do
		local text = (guiObject :: TextLabel).Text
		if text ~= "" then
			table.insert(texts, `{guiObject.ClassName} "{text}"`)
		elseif guiObject:IsA("TextBox") and guiObject.PlaceholderText ~= "" then
			table.insert(texts, `TextBox (placeholder "{guiObject.PlaceholderText}")`)
		end
	end
	return table.concat(texts, "\n")
end

return {
	describeMatches = describeMatches,
	describeScreen = describeScreen,
	isShown = isShown,
	queryShown = queryShown,
	queryShownByPlaceholder = queryShownByPlaceholder,
	queryShownByText = queryShownByText,
}
