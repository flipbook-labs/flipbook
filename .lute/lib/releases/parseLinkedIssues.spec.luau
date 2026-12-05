local test = require("@std/test")

local parseLinkedIssues = require("@scripts/lib/releases/parseLinkedIssues")

local REPO = "flipbook-labs/flipbook"

test.case("splits the repository's linked issues into open and closed", function(asserts)
	local linked = parseLinkedIssues(`734 700 OPEN {REPO}\n733 701 CLOSED {REPO}`, REPO)
	asserts.eq(1, #linked.open)
	asserts.eq(700, linked.open[1].number)
	asserts.eq(734, linked.open[1].pr)
	asserts.eq(1, #linked.closed)
	asserts.eq(701, linked.closed[1].number)
end)

test.case("leaves out issues in other repositories", function(asserts)
	local linked = parseLinkedIssues("734 12 OPEN flipbook-labs/storyteller", REPO)
	asserts.eq(0, #linked.open)
	asserts.eq(0, #linked.closed)
end)

test.case("lists an issue once when two pull requests link it", function(asserts)
	local linked = parseLinkedIssues(`734 700 OPEN {REPO}\n733 700 OPEN {REPO}`, REPO)
	asserts.eq(1, #linked.open)
	asserts.eq(734, linked.open[1].pr)
end)
