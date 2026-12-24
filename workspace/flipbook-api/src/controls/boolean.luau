local ControlType = require("../ControlType")
local types = require("../types")

type BooleanControl = types.BooleanControl

local function createBooleanControl(default: boolean?): BooleanControl
	if default ~= nil and typeof(default) ~= "boolean" then
		error(`expected default to be a boolean, got {typeof(default)}`)
	end

	return {
		type = ControlType.Boolean,
		default = default,
	}
end

return createBooleanControl
