local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Log = require("@pkg/Log")

local LogsStore = require("@root/Logs/LogsStore")

local function stringToLogLevel(logLevel: string?)
	if logLevel == "info" then
		return Log.LogLevel.Information
	elseif logLevel == "warn" or logLevel == "warning" then
		return Log.LogLevel.Warning
	elseif logLevel == "debug" then
		return Log.LogLevel.Debugging
	elseif logLevel == "err" or logLevel == "error" then
		return Log.LogLevel.Error
	end
	return Log.LogLevel.Warning
end

local logConfig = FlipbookRuntime.getLogConfig()

local sinks = {
	Log.LogSink.new(function(event)
		LogsStore.get().addLine(event)
	end),
}

if logConfig.isOutputLoggingEnabled then
	table.insert(sinks, Log.Common.RobloxLogSink())
end

local logger = Log.Logger.new(
	{
		Log.Common.Enrichers.LogLevelEnricher(),
		Log.Common.Enrichers.DynSourceEnricher(true),
	},
	sinks,
	{
		Log.Common.Filters.MinLevelFilter(stringToLogLevel(logConfig.logLevel)),
	}
)

return logger
