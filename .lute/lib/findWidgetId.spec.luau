local test = require("@std/test")

local findWidgetId = require("@scripts/lib/findWidgetId")

-- Studio's own wording, with a second Flipbook build added to the list.
local LISTING = table.concat({
	"Note the pluginGUI may or may not actually be open. if capturing screenshot fails, it's probably because the plugin is not open",
	"- plugin_gui_id: rplg_sabuiltin_Ribbon.rbxm_Ribbon | plugin: Ribbon | dataModel: Standalone | type: Standalone",
	"- plugin_gui_id: edit_user_Flipbook.rbxm_Flipbook [89dca8166] | plugin: Flipbook.rbxm | dataModel: Edit | type: Local",
	"- plugin_gui_id: edit_user_FlipbookValidationErrors.rbxm_Flipbook [7c3bdc773] | plugin: FlipbookValidationErrors.rbxm | dataModel: Edit | type: Local",
}, "\n")

local function getProblem(query: string): string
	local ok, problem = pcall(findWidgetId, LISTING, query)
	return if ok then "" else tostring(problem)
end

test.case("returns the whole id of the only widget that matches", function(asserts)
	asserts.eq("edit_user_FlipbookValidationErrors.rbxm_Flipbook [7c3bdc773]", findWidgetId(LISTING, "7c3bdc773"))
end)

test.case("matches the query as plain text", function(asserts)
	asserts.eq("edit_user_Flipbook.rbxm_Flipbook [89dca8166]", findWidgetId(LISTING, "Flipbook [89dca8166]"))
end)

test.case("rejects a query that no widget matches, and shows what Studio listed", function(asserts)
	local problem = getProblem("Rojo")

	asserts.strContains(problem, 'matching "Rojo", found 0')
	asserts.strContains(problem, "rplg_sabuiltin_Ribbon.rbxm_Ribbon")
end)

test.case("rejects a query that several widgets match", function(asserts)
	asserts.strContains(getProblem("Flipbook"), 'matching "Flipbook", found 2')
end)

test.case("only matches against widget ids", function(asserts)
	asserts.strContains(getProblem("Standalone"), "found 0")
end)
