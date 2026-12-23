--[[
	Embedded Flipbook runs in the Client data model, which Studio only has during
	a playtest. So this picks Client when it's there, and Edit when it isn't.

	`state` is the reply from Studio MCP's `get_studio_state` tool, which names
	the data models on a line like `- Available DataModels: Client, Server`.
]]
local function chooseViewportDataModel(state: string): "Client" | "Edit"
	local dataModels = state:match("Available DataModels: ([^\n]*)") or ""
	return if dataModels:find("Client", 1, true) then "Client" else "Edit"
end

return chooseViewportDataModel
