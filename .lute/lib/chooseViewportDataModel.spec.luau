local test = require("@std/test")

local chooseViewportDataModel = require("@scripts/lib/chooseViewportDataModel")

test.case("chooses Client during a playtest", function(asserts)
	local state = table.concat({
		"- Current Studio Mode: Play",
		"- Available DataModels: Client, Server",
		"- Focused DataModel in the viewport: Client",
		"- Edit is also available during this playtest to tools whose description says so",
	}, "\n")

	asserts.eq("Client", chooseViewportDataModel(state))
end)

test.case("chooses Edit when there's no playtest", function(asserts)
	local state = table.concat({
		"- Current Studio Mode: Edit",
		"- Available DataModels: Edit",
		"- Focused DataModel in the viewport: Edit",
	}, "\n")

	asserts.eq("Edit", chooseViewportDataModel(state))
end)

test.case("ignores Client outside the list of available data models", function(asserts)
	local state = table.concat({
		"- Available DataModels: Edit",
		"- Focused DataModel in the viewport: Client",
	}, "\n")

	asserts.eq("Edit", chooseViewportDataModel(state))
end)
