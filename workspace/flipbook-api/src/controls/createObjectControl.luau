local ControlType = require("../ControlType")
local types = require("../types")

type ObjectControl = types.ObjectControl

local function createObjectControl(default: Instance?): ObjectControl
	if default ~= nil and typeof(default) ~= "Instance" then
		error(`expected default to be an Instance, got {typeof(default)}`)
	end

	return {
		type = ControlType.Object,
		default = default,
	}
end

return createObjectControl
