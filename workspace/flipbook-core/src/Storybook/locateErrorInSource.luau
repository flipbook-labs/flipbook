export type LocatedError = {
	lines: { [number]: boolean },
	firstLine: number?,
}

local function escapePattern(str: string): string
	local escaped = str:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
	return escaped
end

local function isInternalFrame(prefix: string): boolean
	return prefix:find("PluginDebugService", 1, true) ~= nil
		or prefix:find("Packages%._Index") ~= nil
		or prefix:find("Packages%.Storyteller") ~= nil
end

local function addLine(lines: { [number]: boolean }, lineNumber: number?, totalLines: number)
	if lineNumber and lineNumber >= 1 and lineNumber <= totalLines then
		lines[lineNumber] = true
	end
end

local function getFirstLine(lines: { [number]: boolean }): number?
	local first: number? = nil
	for lineNumber in lines do
		if first == nil or lineNumber < first then
			first = lineNumber
		end
	end
	return first
end

local function findExplicitLines(
	errorMessage: string,
	totalLines: number,
	moduleName: string?,
	moduleFullName: string?
): { [number]: boolean }
	local lines: { [number]: boolean } = {}

	if moduleFullName and moduleFullName ~= "" then
		local escaped = escapePattern(moduleFullName)
		for lineStr in errorMessage:gmatch(`%[string "{escaped}"%]:(%d+)`) do
			addLine(lines, tonumber(lineStr), totalLines)
		end
		for lineStr in errorMessage:gmatch(`{escaped}:(%d+)`) do
			addLine(lines, tonumber(lineStr), totalLines)
		end
	end

	if next(lines) == nil and moduleName and moduleName ~= "" then
		local escaped = escapePattern(moduleName)
		for lineStr in errorMessage:gmatch(`%[string "[^"]*{escaped}"%]:(%d+)`) do
			addLine(lines, tonumber(lineStr), totalLines)
		end
		for lineStr in errorMessage:gmatch(`{escaped}:(%d+)`) do
			addLine(lines, tonumber(lineStr), totalLines)
		end
	end

	if next(lines) == nil then
		for prefix, lineStr in errorMessage:gmatch("([^\n:]+):(%d+):") do
			if not isInternalFrame(prefix) then
				addLine(lines, tonumber(lineStr), totalLines)
			end
		end
	end

	return lines
end

local function lineDefinesKey(line: string, key: string): boolean
	local escaped = escapePattern(key)
	if line:match(`^%s*{escaped}%s*=`) then
		return true
	end
	if line:match(`^%s*%[%s*"{escaped}"%s*%]%s*=`) or line:match(`^%s*%[%s*'{escaped}'%s*%]%s*=`) then
		return true
	end
	return false
end

local function getIndent(line: string): number
	local leading = line:match("^(%s*)") or ""
	return #leading
end

local function findBlockRange(sourceLines: { string }, startLine: number, maxLine: number): (number, number)
	local depth = 0
	local sawBrace = false

	for index = startLine, maxLine do
		local line = sourceLines[index]
		for char in line:gmatch("[{}]") do
			if char == "{" then
				depth += 1
				sawBrace = true
			elseif char == "}" then
				depth -= 1
			end
		end

		if sawBrace and depth <= 0 then
			return startLine, index
		end
	end

	return startLine, maxLine
end

local function findKeyLine(sourceLines: { string }, key: string, startLine: number, endLine: number): number?
	for index = startLine, endLine do
		if lineDefinesKey(sourceLines[index], key) then
			return index
		end
	end
	return nil
end

local function findReturnLine(sourceLines: { string }): number?
	for index = #sourceLines, 1, -1 do
		if sourceLines[index]:match("^%s*return%s+") then
			return index
		end
	end
	return nil
end

local function extractFieldHint(text: string): string?
	local quoted = text:match('"([%w_]+)" must be')
		or text:match('"([%w_]+)%[%d+%]" must be')
		or text:match('"([%w_]+)" keys must be')
		or text:match('missing required field "([%w_]+)"')
	if quoted then
		return quoted
	end

	if text:find("default value", 1, true) or text:find("not found in 'items'", 1, true) then
		return "default"
	end

	if text:find('invalid "type" field', 1, true) or text:find("unknown type", 1, true) then
		return "type"
	end

	return nil
end

local function locateControlErrors(sourceLines: { string }, errorMessage: string, lines: { [number]: boolean })
	local totalLines = #sourceLines
	local controlsStart = 1
	local controlsEnd = totalLines

	local controlsLine = findKeyLine(sourceLines, "controls", 1, totalLines)
	if controlsLine then
		controlsStart, controlsEnd = findBlockRange(sourceLines, controlsLine, totalLines)
	end

	for messageLine in errorMessage:gmatch("[^\n]+") do
		local controlName = messageLine:match('control "([^"]+)"')
		if controlName then
			local keyLine = findKeyLine(sourceLines, controlName, controlsStart, controlsEnd)
				or findKeyLine(sourceLines, controlName, 1, totalLines)
			if keyLine then
				local fieldHint = extractFieldHint(messageLine)
				local targetLine = keyLine
				--[[
					When the error names a field, such as `default`, the highlight moves
					from the control's key to that field's line. That search only runs
					when the key's line opens a table with `{`. When the control's value
					is a variable or a call, such as `count = countControl,`, the search
					would run on into the next control and could find that control's
					field instead, so the key stays highlighted.
				]]
				local opensTable = sourceLines[keyLine]:find("{", 1, true) ~= nil
				if fieldHint and opensTable then
					local blockStart, blockEnd = findBlockRange(sourceLines, keyLine, totalLines)
					if blockEnd > blockStart then
						local keyIndent = getIndent(sourceLines[keyLine])
						for index = blockStart + 1, blockEnd do
							if
								getIndent(sourceLines[index]) > keyIndent
								and lineDefinesKey(sourceLines[index], fieldHint)
							then
								targetLine = index
								break
							end
						end
					end
				end
				addLine(lines, targetLine, totalLines)
			end
		end
	end
end

local function locateStoryEntryRange(sourceLines: { string }, entryLabel: string): (number?, number?)
	local totalLines = #sourceLines
	local escaped = escapePattern(entryLabel)

	for index = 1, totalLines do
		local line = sourceLines[index]
		if
			line:match(`name%s*=%s*"{escaped}"`)
			or line:match(`id%s*=%s*"{escaped}"`)
			or lineDefinesKey(line, entryLabel)
		then
			local startLine = index
			while startLine > 1 and not sourceLines[startLine]:match("{") do
				startLine -= 1
			end
			return findBlockRange(sourceLines, startLine, totalLines)
		end
	end

	return nil, nil
end

local function locateErrorInSource(
	source: string,
	errorMessage: string,
	moduleName: string?,
	moduleFullName: string?
): LocatedError
	if source == "" or errorMessage == "" then
		return {
			lines = {},
			firstLine = nil,
		}
	end

	local sourceLines = source:split("\n")
	local totalLines = #sourceLines

	local lines = findExplicitLines(errorMessage, totalLines, moduleName, moduleFullName)

	if next(lines) == nil and errorMessage:find('control "', 1, true) then
		locateControlErrors(sourceLines, errorMessage, lines)
	end

	if next(lines) == nil then
		local storyLabel = errorMessage:match('Story "([^"]+)" is malformed')
		local entryStart: number? = nil
		local entryEnd: number? = nil
		if storyLabel then
			entryStart, entryEnd = locateStoryEntryRange(sourceLines, storyLabel)
		end

		local fieldHint = extractFieldHint(errorMessage)
		if entryStart and entryEnd then
			local fieldLine = if fieldHint then findKeyLine(sourceLines, fieldHint, entryStart, entryEnd) else nil
			addLine(lines, fieldLine or entryStart, totalLines)
		elseif fieldHint then
			local fieldLine = if storyLabel then nil else findKeyLine(sourceLines, fieldHint, 1, totalLines)
			addLine(lines, fieldLine or findReturnLine(sourceLines), totalLines)
		elseif
			errorMessage:find("expected a story table", 1, true)
			or errorMessage:find("expected a table", 1, true)
			or errorMessage:find("cannot define both", 1, true)
		then
			addLine(lines, findReturnLine(sourceLines), totalLines)
		end
	end

	return {
		lines = lines,
		firstLine = getFirstLine(lines),
	}
end

return locateErrorInSource
