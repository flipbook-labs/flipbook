local ControlType = require("../ControlType")
local types = require("../types")

type ColorControl = types.ColorControl

local function createColorControl(default: (Color3 | string)?): ColorControl
	local defaultColor: Color3? = nil

	if typeof(default) == "string" then
		defaultColor = Color3.fromHex(default)
	elseif typeof(default) == "Color3" then
		defaultColor = default
	elseif default ~= nil then
		error(`expected default to be a Color3 or hex string, got {typeof(default)}`)
	end

	return {
		type = ControlType.Color,
		default = defaultColor,
	}
end

return createColorControl
