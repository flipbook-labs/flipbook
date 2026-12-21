--[[
	Studio MCP's `list_plugin_guis` tool gives each widget an id made from the
	plugin's file name and the widget's name, and lists each one on a line like
	this:

		- plugin_gui_id: edit_user_Flipbook.rbxm_Flipbook [7c3bdc773] | plugin: Flipbook.rbxm | ...

	This finds the one id in that listing that contains `query`, so callers can
	pass the part they know, such as the commit in brackets. It errors when no
	id matches, or when several do, rather than guess which widget to capture.
]]
local function findWidgetId(listing: string, query: string): string
	local widgetIds = {}
	for widgetId in listing:gmatch("plugin_gui_id: (.-) | plugin:") do
		if widgetId:find(query, 1, true) then
			table.insert(widgetIds, widgetId)
		end
	end
	if #widgetIds ~= 1 then
		error(`expected one widget matching "{query}", found {#widgetIds}. Studio lists:\n{listing}`)
	end
	return widgetIds[1]
end

return findWidgetId
