export type ParsedStoryError = {
	summary: string,
	stackTrace: string?,
}

local function isStackFrameLine(line: string): boolean
	return line:match('^%s*%[string "') ~= nil
		or line:match("^%s*Stack Begin") ~= nil
		or line:match("^%s*Stack End") ~= nil
		or line:match(":%d+ function ") ~= nil
		or line:match("^%s*Script '") ~= nil
end

local function isInternalLocation(location: string): boolean
	if location:match("%.story$") or location:match("%.storybook$") then
		return false
	end

	return location:find("PluginDebugService", 1, true) ~= nil
		or location:find("Packages._Index", 1, true) ~= nil
		or location:find("Packages.Storyteller", 1, true) ~= nil
		or location:find("Packages.ModuleLoader", 1, true) ~= nil
end

local function stripInternalLocationPrefix(line: string): string
	local location, stripped = line:match('^%[string "([^"]+)"%]:%d+:%s*(.+)$')
	if location and stripped then
		return if isInternalLocation(location) then stripped else line
	end

	local pathLocation, pathStripped = line:match("^([^%s:]+):%d+:%s*(.+)$")
	if pathLocation and pathStripped then
		return if isInternalLocation(pathLocation) then pathStripped else line
	end

	return line
end

local function parseStoryError(errorMessage: string): ParsedStoryError
	local lines = errorMessage:split("\n")
	if #lines <= 1 then
		return {
			summary = stripInternalLocationPrefix(errorMessage),
			stackTrace = nil,
		}
	end

	for index = 2, #lines do
		if isStackFrameLine(lines[index]) then
			local summaryLines = table.clone(lines)
			for removeIndex = #summaryLines, index, -1 do
				table.remove(summaryLines, removeIndex)
			end
			summaryLines[1] = stripInternalLocationPrefix(summaryLines[1])

			local stackLines: { string } = {}
			for stackIndex = index, #lines do
				if lines[stackIndex] ~= "" then
					table.insert(stackLines, lines[stackIndex])
				end
			end

			return {
				summary = table.concat(summaryLines, "\n"),
				stackTrace = if #stackLines > 0 then table.concat(stackLines, "\n") else nil,
			}
		end
	end

	lines[1] = stripInternalLocationPrefix(lines[1])
	return {
		summary = table.concat(lines, "\n"),
		stackTrace = nil,
	}
end

return parseStoryError
