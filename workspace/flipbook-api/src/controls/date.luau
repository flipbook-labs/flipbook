local ControlType = require("../ControlType")
local types = require("../types")

type DateControl = types.DateControl

local function createDateControl(default: (DateTime | string)?): DateControl
	local defaultDate: DateTime? = nil

	if typeof(default) == "string" then
		-- `DateTime.fromIsoDate` returns nil for malformed strings at runtime
		-- even though Roblox's type definitions declare a non-optional DateTime.
		local parsed: DateTime? = DateTime.fromIsoDate(default)
		if not parsed then
			error(`invalid ISO date "{default}"`)
		end
		defaultDate = parsed
	elseif typeof(default) == "DateTime" then
		defaultDate = default
	elseif default ~= nil then
		error(`expected default to be a DateTime or ISO date string, got {typeof(default)}`)
	end

	return {
		type = ControlType.Date,
		default = defaultDate,
	}
end

return createDateControl
