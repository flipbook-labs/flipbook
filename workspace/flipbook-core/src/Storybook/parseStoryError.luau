export type ParsedStoryError = {
	summary: string,
	stackTrace: string?,
	stackLineCount: number,
}

local function isStackFrameLine(line: string): boolean
	return line:match('^%s*%[string "') ~= nil
		or line:match("^%s*Stack Begin") ~= nil
		or line:match("^%s*Stack End") ~= nil
		or line:match(":%d+ function ") ~= nil
		or line:match("^%s*Script '") ~= nil
end

local function stripLocationPrefix(line: string): string
	local stripped = line:match('^%[string "[^"]+"%]:%d+:%s*(.+)$')
	if stripped then
		return stripped
	end

	local pathStripped = line:match("^[^%s:]+:%d+:%s*(.+)$")
	if pathStripped then
		return pathStripped
	end

	return line
end

local function parseStoryError(errorMessage: string): ParsedStoryError
	local lines = errorMessage:split("\n")
	if #lines <= 1 then
		return {
			summary = stripLocationPrefix(errorMessage),
			stackTrace = nil,
			stackLineCount = 0,
		}
	end

	for index = 2, #lines do
		if isStackFrameLine(lines[index]) then
			local summaryLines = table.clone(lines)
			for removeIndex = #summaryLines, index, -1 do
				table.remove(summaryLines, removeIndex)
			end
			summaryLines[1] = stripLocationPrefix(summaryLines[1])

			local stackLines: { string } = {}
			for stackIndex = index, #lines do
				if lines[stackIndex] ~= "" then
					table.insert(stackLines, lines[stackIndex])
				end
			end

			return {
				summary = table.concat(summaryLines, "\n"),
				stackTrace = if #stackLines > 0 then table.concat(stackLines, "\n") else nil,
				stackLineCount = #stackLines,
			}
		end
	end

	lines[1] = stripLocationPrefix(lines[1])
	return {
		summary = table.concat(lines, "\n"),
		stackTrace = nil,
		stackLineCount = 0,
	}
end

return parseStoryError
