local ReactRoblox = require("@pkg/ReactRoblox")

local act = ReactRoblox.act

local DEFAULT_INTERVAL_SECONDS = 0.05
local DEFAULT_TIMEOUT_SECONDS = 3

export type Options = {
	timeout: number?,
	interval: number?,
}

local function waitUntil(predicate: () -> boolean, options: Options?): boolean
	local timeout = if options and options.timeout then options.timeout else DEFAULT_TIMEOUT_SECONDS
	local interval = if options and options.interval then options.interval else DEFAULT_INTERVAL_SECONDS

	local elapsed = 0
	while elapsed < timeout do
		if predicate() then
			return true
		end
		act(function()
			task.wait(interval)
		end)
		elapsed += interval
	end

	return predicate()
end

return waitUntil
