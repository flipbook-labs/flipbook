--[[
	A squash merge on GitHub ends its commit subject with the pull request's
	number, such as "Add a thing (#42)". Given commit subjects, one per line,
	this returns those numbers in the order they appear, each once. A subject
	without a trailing number, such as a commit pushed straight to the branch,
	is skipped.
]]
local function parsePullRequestNumbers(subjects: string): { number }
	local numbers: { number } = {}
	local seen: { [number]: true } = {}
	for line in subjects:gmatch("[^\n]+") do
		local digits = line:match("%(#(%d+)%)%s*$")
		local number = if digits then tonumber(digits) else nil
		if number and not seen[number] then
			seen[number] = true
			table.insert(numbers, number)
		end
	end
	return numbers
end

return parsePullRequestNumbers
