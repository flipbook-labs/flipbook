--[=[
	Removes the shortest leading space/tab indentation shared across non-blank
	lines, and trims a blank first or last line. Keeps inline
	`ModuleScript.Source` fixtures indented alongside surrounding test code.

	Before:
		dedent([[
			return {
				name = "Example",
			}
		]])

	After:
		return {
			name = "Example",
		}
]=]
local function dedent(source: string): string
	local lines = source:split("\n")

	if #lines > 0 and lines[1]:match("^[ \t]*$") then
		table.remove(lines, 1)
	end
	if #lines > 0 and lines[#lines]:match("^[ \t]*$") then
		table.remove(lines, #lines)
	end

	local minIndent: number? = nil
	for _, line in lines do
		if line:match("%S") then
			local indent = line:match("^([ \t]*)") or ""
			if minIndent == nil or #indent < minIndent then
				minIndent = #indent
			end
		end
	end

	if minIndent == nil or minIndent == 0 then
		return table.concat(lines, "\n")
	end

	local result = table.create(#lines)
	for index, line in lines do
		if line:match("%S") then
			result[index] = line:sub(minIndent + 1)
		else
			result[index] = ""
		end
	end

	return table.concat(result, "\n")
end

return dedent
