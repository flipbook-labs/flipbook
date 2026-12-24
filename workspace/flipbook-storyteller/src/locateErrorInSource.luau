export type LocatedError = {
	lines: { [number]: boolean },
	firstLine: number?,
}

type FrameLocation = {
	location: string,
	lineNumber: number,
}

type LineRange = {
	startLine: number,
	endLine: number,
}

local function escapePattern(str: string): string
	local escaped = str:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")
	return escaped
end

local function isInternalLocation(location: string): boolean
	-- Stack-frame paths for .story and .storybook modules are never internal,
	-- even when a dev build loads example stories under PluginDebugService or
	-- a package folder.
	if location:match("%.story$") or location:match("%.storybook$") then
		return false
	end

	return location:find("PluginDebugService", 1, true) ~= nil
		or location:find("Packages._Index", 1, true) ~= nil
		or location:find("Packages.Storyteller", 1, true) ~= nil
		or location:find("Packages.ModuleLoader", 1, true) ~= nil
end

local function locationMatchesModuleName(location: string, moduleName: string): boolean
	if location == moduleName then
		return true
	end

	local suffixLength = #moduleName
	if #location <= suffixLength or location:sub(-suffixLength) ~= moduleName then
		return false
	end

	local boundary = location:sub(-suffixLength - 1, -suffixLength - 1)
	return boundary == "." or boundary == "/"
end

local function extractFrameLocations(errorMessage: string): { FrameLocation }
	local frames: { FrameLocation } = {}

	for location, lineStr in errorMessage:gmatch('%[string "([^"]+)"%]:(%d+)') do
		local lineNumber = tonumber(lineStr)
		if lineNumber then
			table.insert(frames, {
				location = location,
				lineNumber = lineNumber,
			})
		end
	end

	for location, lineStr in errorMessage:gmatch("Script '([^']+)', Line (%d+)") do
		local lineNumber = tonumber(lineStr)
		if lineNumber then
			table.insert(frames, {
				location = location,
				lineNumber = lineNumber,
			})
		end
	end

	--[[
		Remove already-parsed bracketed and Script frames before scanning for
		bare `path:line` tokens so partial segments inside them are not matched
		again. Keep spaces in bare paths because ModuleLoader strips
		`[string "..."]` around syntax-error paths and Roblox instance names
		can contain spaces.
	]]
	local remainder = errorMessage:gsub('%[string "[^"]+"%]:%d+', " "):gsub("Script '[^']+', Line %d+", " ")
	for rawLocation, lineStr in remainder:gmatch('([^\n:"]+):(%d+)') do
		local location = rawLocation:match("^%s*(.-)%s*$") or ""
		local lineNumber = tonumber(lineStr)
		if lineNumber and location:match("%a") ~= nil then
			table.insert(frames, {
				location = location,
				lineNumber = lineNumber,
			})
		end
	end

	return frames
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
	local frames = extractFrameLocations(errorMessage)

	if moduleFullName and moduleFullName ~= "" then
		for _, frame in frames do
			if frame.location == moduleFullName then
				addLine(lines, frame.lineNumber, totalLines)
			end
		end
	end

	if next(lines) == nil and moduleName and moduleName ~= "" then
		for _, frame in frames do
			if locationMatchesModuleName(frame.location, moduleName) then
				addLine(lines, frame.lineNumber, totalLines)
			end
		end
	end

	local hasModuleIdentity = (moduleFullName ~= nil and moduleFullName ~= "")
		or (moduleName ~= nil and moduleName ~= "")

	if next(lines) == nil and not hasModuleIdentity then
		for _, frame in frames do
			if not isInternalLocation(frame.location) then
				addLine(lines, frame.lineNumber, totalLines)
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

local function hasTopLevelInteriorComma(line: string): boolean
	local trimmed = line:gsub("%s+$", ""):gsub(",$", "")
	local depth = 0
	local quoteChar: string? = nil

	for index = 1, #trimmed do
		local char = trimmed:sub(index, index)
		if quoteChar then
			if char == quoteChar and trimmed:sub(index - 1, index - 1) ~= "\\" then
				quoteChar = nil
			end
		elseif char == '"' or char == "'" then
			quoteChar = char
		elseif char == "(" or char == "{" or char == "[" then
			depth += 1
		elseif char == ")" or char == "}" or char == "]" then
			depth -= 1
		elseif char == "," and depth == 0 then
			return true
		end
	end

	return false
end

local function findArrayItemLine(
	sourceLines: { string },
	startLine: number,
	endLine: number,
	targetIndex: number
): number?
	if endLine <= startLine or targetIndex < 1 then
		return nil
	end

	local depth = 0
	for char in sourceLines[startLine]:gmatch("[{}]") do
		if char == "{" then
			depth += 1
		elseif char == "}" then
			depth -= 1
		end
	end

	if depth ~= 1 then
		return nil
	end

	local itemCount = 0
	for index = startLine + 1, endLine - 1 do
		local line = sourceLines[index]
		local trimmed = line:match("^%s*(.-)%s*$") or ""
		local isComment = trimmed:sub(1, 2) == "--"
		if depth == 1 and trimmed ~= "" and not isComment and trimmed:sub(1, 1) ~= "}" then
			if hasTopLevelInteriorComma(trimmed) then
				return nil
			end
			itemCount += 1
			if itemCount == targetIndex then
				return index
			end
		end

		for char in line:gmatch("[{}]") do
			if char == "{" then
				depth += 1
			elseif char == "}" then
				depth -= 1
			end
		end
	end

	return nil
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

local function extractFieldHint(text: string): (string?, number?)
	local indexedField, itemIndexStr = text:match('"([%w_]+)%[(%d+)%]" must be')
	if indexedField and itemIndexStr then
		return indexedField, tonumber(itemIndexStr)
	end

	local quoted = text:match('"([%w_]+)" must be')
		or text:match('"([%w_]+)" keys must be')
		or text:match('missing required field "([%w_]+)"')
		or text:match("`([%w_]+)` must be")
		or text:match("`([%w_]+)` must contain")
	if quoted then
		return quoted, nil
	end

	if
		text:find("default value", 1, true)
		or text:find("not found in 'items'", 1, true)
		or text:find('not found in "items"', 1, true)
	then
		return "default", nil
	end

	if text:find('invalid "type" field', 1, true) or text:find("unknown type", 1, true) then
		return "type", nil
	end

	return nil, nil
end

local function narrowToIndexedItem(
	sourceLines: { string },
	fieldLine: number,
	maxLine: number,
	indexHint: number?
): number
	if indexHint and sourceLines[fieldLine]:match("=%s*{") then
		local blockStart, blockEnd = findBlockRange(sourceLines, fieldLine, maxLine)
		local itemLine = findArrayItemLine(sourceLines, blockStart, blockEnd, indexHint)
		if itemLine then
			return itemLine
		end
	end
	return fieldLine
end

local function findControlBlockRanges(sourceLines: { string }): { LineRange }
	local totalLines = #sourceLines
	local ranges: { LineRange } = {}
	local index = 1

	while index <= totalLines do
		if lineDefinesKey(sourceLines[index], "controls") and sourceLines[index]:match("=%s*{") then
			local startLine, endLine = findBlockRange(sourceLines, index, totalLines)
			table.insert(ranges, {
				startLine = startLine,
				endLine = endLine,
			})
			index = endLine + 1
		else
			index += 1
		end
	end

	return ranges
end

local function findTopLevelKeyLinesInBlock(
	sourceLines: { string },
	key: string,
	blockStart: number,
	blockEnd: number
): { number }
	local matches: { number } = {}
	local depth = 0

	for char in sourceLines[blockStart]:gmatch("[{}]") do
		if char == "{" then
			depth += 1
		elseif char == "}" then
			depth -= 1
		end
	end

	for index = blockStart + 1, blockEnd do
		local line = sourceLines[index]
		if depth == 1 and lineDefinesKey(line, key) then
			table.insert(matches, index)
		end
		for char in line:gmatch("[{}]") do
			if char == "{" then
				depth += 1
			elseif char == "}" then
				depth -= 1
			end
		end
	end

	return matches
end

local function findControlKeyLines(
	sourceLines: { string },
	controlBlocks: { LineRange },
	controlName: string
): { number }
	local matches: { number } = {}

	if #controlBlocks > 0 then
		for _, block in controlBlocks do
			for _, lineNumber in findTopLevelKeyLinesInBlock(sourceLines, controlName, block.startLine, block.endLine) do
				table.insert(matches, lineNumber)
			end
		end
	end

	if #matches == 0 then
		for index = 1, #sourceLines do
			if lineDefinesKey(sourceLines[index], controlName) then
				table.insert(matches, index)
			end
		end
	end

	return matches
end

local function locateControlErrors(sourceLines: { string }, errorMessage: string, lines: { [number]: boolean })
	local totalLines = #sourceLines
	local controlBlocks = findControlBlockRanges(sourceLines)

	for messageLine in errorMessage:gmatch("[^\n]+") do
		local controlName = messageLine:match('control "([^"]+)"')
		if controlName then
			--[[
				Storyteller control errors do not name which story in a story
				group failed. When several `controls` blocks define the same
				control name, skip highlighting rather than guessing the wrong
				definition.
			]]
			local matches = findControlKeyLines(sourceLines, controlBlocks, controlName)
			local keyLine = if #matches == 1 then matches[1] else nil
			if keyLine then
				local fieldHint, indexHint = extractFieldHint(messageLine)
				local targetLine = keyLine
				--[[
					Only search inside inline table definitions (`key = {`).
					`findBlockRange` scans forward until it finds a `{`, so for
					a control that references a variable or helper call it
					could cross into the next control and highlight its field.
				]]
				local opensTable = sourceLines[keyLine]:match("=%s*{") ~= nil
				if fieldHint and opensTable then
					local blockStart, blockEnd = findBlockRange(sourceLines, keyLine, totalLines)
					if blockEnd > blockStart then
						local keyIndent = getIndent(sourceLines[keyLine])
						for index = blockStart + 1, blockEnd do
							if
								getIndent(sourceLines[index]) > keyIndent
								and lineDefinesKey(sourceLines[index], fieldHint)
							then
								targetLine = narrowToIndexedItem(sourceLines, index, blockEnd, indexHint)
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
		if line:match(`name%s*=%s*"{escaped}"`) or line:match(`id%s*=%s*"{escaped}"`) then
			local startLine = index
			while startLine > 1 and not sourceLines[startLine]:find("{", 1, true) do
				startLine -= 1
			end
			return findBlockRange(sourceLines, startLine, totalLines)
		end

		if lineDefinesKey(line, entryLabel) then
			if line:match("=%s*{") then
				return findBlockRange(sourceLines, index, totalLines)
			end
			return index, index
		end
	end

	return nil, nil
end

local function locateStoryEntryByIndex(sourceLines: { string }, entryIndex: number): (number?, number?)
	local totalLines = #sourceLines
	local storiesLine = findKeyLine(sourceLines, "stories", 1, totalLines)
	if not storiesLine or not sourceLines[storiesLine]:match("=%s*{") then
		return nil, nil
	end

	local storiesStart, storiesEnd = findBlockRange(sourceLines, storiesLine, totalLines)
	local itemLine = findArrayItemLine(sourceLines, storiesStart, storiesEnd, entryIndex)
	if not itemLine then
		return nil, nil
	end

	if sourceLines[itemLine]:find("{", 1, true) then
		return findBlockRange(sourceLines, itemLine, storiesEnd)
	end
	return itemLine, itemLine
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

	local isControlError = errorMessage:find('control "', 1, true) ~= nil
	if next(lines) == nil and isControlError then
		locateControlErrors(sourceLines, errorMessage, lines)
	end

	if next(lines) == nil and not isControlError then
		local storyLabel = errorMessage:match('Story "([^"]+)" is malformed')
		local storyIndexStr = errorMessage:match("Story at index (%d+) is malformed")
		local entryStart: number? = nil
		local entryEnd: number? = nil

		if storyLabel then
			entryStart, entryEnd = locateStoryEntryRange(sourceLines, storyLabel)
		elseif storyIndexStr then
			local storyIndex = tonumber(storyIndexStr)
			if storyIndex then
				entryStart, entryEnd = locateStoryEntryByIndex(sourceLines, storyIndex)
			end
		end

		local fieldHint, indexHint = extractFieldHint(errorMessage)
		if entryStart and entryEnd then
			local fieldLine = if fieldHint then findKeyLine(sourceLines, fieldHint, entryStart, entryEnd) else nil
			local targetLine = if fieldLine
				then narrowToIndexedItem(sourceLines, fieldLine, entryEnd, indexHint)
				else entryStart
			addLine(lines, targetLine, totalLines)
		elseif fieldHint then
			local fieldLine = if storyLabel or storyIndexStr
				then nil
				else findKeyLine(sourceLines, fieldHint, 1, totalLines)
			local targetLine = if fieldLine
				then narrowToIndexedItem(sourceLines, fieldLine, totalLines, indexHint)
				else findReturnLine(sourceLines)
			addLine(lines, targetLine, totalLines)
		elseif
			errorMessage:find("expected a story table", 1, true)
			or errorMessage:find("expected a table", 1, true)
			or errorMessage:find("cannot define both", 1, true)
		then
			addLine(lines, findReturnLine(sourceLines), totalLines)
		else
			local duplicateName = errorMessage:match('Two Stories named "([^"]+)" collide')
			local duplicateId = errorMessage:match('Story id "([^"]+)" is duplicated')
			if duplicateName then
				local escaped = escapePattern(duplicateName)
				for index = 1, totalLines do
					if sourceLines[index]:match(`name%s*=%s*"{escaped}"`) then
						addLine(lines, index, totalLines)
					end
				end
			elseif duplicateId then
				local escaped = escapePattern(duplicateId)
				for index = 1, totalLines do
					if
						sourceLines[index]:match(`id%s*=%s*"{escaped}"`)
						or sourceLines[index]:match(`name%s*=%s*"{escaped}"`)
					then
						addLine(lines, index, totalLines)
					end
				end
			end
		end
	end

	return {
		lines = lines,
		firstLine = getFirstLine(lines),
	}
end

return locateErrorInSource
