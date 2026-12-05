local test = require("@std/test")

local parsePullRequestNumbers = require("@scripts/lib/releases/parsePullRequestNumbers")

test.case("reads the number at the end of each squash-merge subject", function(asserts)
	local numbers =
		parsePullRequestNumbers("Publish v2.8.0 (#748)\nShow the error (#734)\nKeep Flipbook running (#733)")
	asserts.eq(3, #numbers)
	asserts.eq(748, numbers[1])
	asserts.eq(734, numbers[2])
	asserts.eq(733, numbers[3])
end)

test.case("skips subjects without a trailing number", function(asserts)
	local numbers = parsePullRequestNumbers("Fix a typo\nMention #12 in passing\nAdd a thing (#42)")
	asserts.eq(1, #numbers)
	asserts.eq(42, numbers[1])
end)

test.case("lists a number once when two subjects name it", function(asserts)
	local numbers = parsePullRequestNumbers("Add a thing (#42)\nRevert part of a thing (#42)")
	asserts.eq(1, #numbers)
end)
