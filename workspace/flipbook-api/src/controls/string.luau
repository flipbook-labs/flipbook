local ControlType = require("../ControlType")
local types = require("../types")

type StringControl = types.StringControl

local function createStringControl(default: string?): StringControl
	if default ~= nil and typeof(default) ~= "string" then
		error(`expected default to be a string, got {typeof(default)}`)
	end

	return {
		type = ControlType.String,
		default = default,
	}
end

return createStringControl
