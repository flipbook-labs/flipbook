local logger = require("@root/logger")

local logCallbacks = table.freeze({
	debug = function(message: string)
		logger:Debug(message)
	end,
	info = function(message: string, detail: unknown?)
		if detail ~= nil then
			logger:Info(message, detail)
		else
			logger:Info(message)
		end
	end,
	warn = function(message: string, detail: unknown?)
		if detail ~= nil then
			logger:Warn(message, detail)
		else
			logger:Warn(message)
		end
	end,
})

return logCallbacks
