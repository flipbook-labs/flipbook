local types = require("@root/types")

type Pluginlike = types.Pluginlike

local defaultPlugin: Pluginlike = {
	GetSetting = function()
		return nil
	end,
	OpenScript = function() end,
	SetSetting = function() end,
}

return defaultPlugin
