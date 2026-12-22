export type AppMode = "PluginWidget" | "EmbeddedClient"

local AppMode = table.freeze({
	PluginWidget = "PluginWidget" :: "PluginWidget",
	EmbeddedClient = "EmbeddedClient" :: "EmbeddedClient",
})

return AppMode
