local types = require("@root/types")

type LogConfig = types.LogConfig

local function getLogConfig(): LogConfig
	return {
		logLevel = _G.LOG_LEVEL,
		isOutputLoggingEnabled = _G.ENABLE_OUTPUT_LOGGING == "true",
	}
end

return getLogConfig
