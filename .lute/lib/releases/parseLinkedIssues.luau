export type LinkedIssue = {
	number: number,
	-- The pull request that links the issue.
	pr: number,
}

export type LinkedIssues = {
	open: { LinkedIssue },
	closed: { LinkedIssue },
}

--[[
	A pull request links an issue when its body uses a closing keyword such as
	"Closes #123", or when someone links them in the Development sidebar. The
	input is one link per line, as "<pr> <issue> <OPEN | CLOSED> <owner/name>",
	where owner/name is the issue's repository.

	This keeps the issues in `repo` and splits them into open and closed. An
	issue that several pull requests link is listed once, under whichever of
	them comes first in `lines`.
]]
local function parseLinkedIssues(lines: string, repo: string): LinkedIssues
	local linked: LinkedIssues = { open = {}, closed = {} }
	local seen: { [number]: true } = {}
	for line in lines:gmatch("[^\n]+") do
		local prDigits, issueDigits, state, issueRepo = line:match("^(%d+) (%d+) (%u+) (%S+)$")
		local pr = if prDigits then tonumber(prDigits) else nil
		local number = if issueDigits then tonumber(issueDigits) else nil
		if pr and number and state and issueRepo == repo then
			if not seen[number] then
				seen[number] = true
				local entry = { number = number, pr = pr }
				table.insert(if state == "OPEN" then linked.open else linked.closed, entry)
			end
		end
	end
	return linked
end

return parseLinkedIssues
