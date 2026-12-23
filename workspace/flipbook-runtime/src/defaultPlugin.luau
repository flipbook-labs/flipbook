local types = require("@root/types")

type Pluginlike = types.Pluginlike

local defaultPlugin: Pluginlike = {
	GetMouse = function()
		-- PluginMouse can't be created outside a plugin. This stand-in only has
		-- the Icon field Flipbook sets, which doesn't satisfy PluginMouse's type.
		-- lute-lint-ignore(no_any)
		return {
			Icon = "",
		} :: any
	end,
	GetSetting = function()
		return nil
	end,
	OpenScript = function() end,
	SetSetting = function() end,
}

return defaultPlugin
