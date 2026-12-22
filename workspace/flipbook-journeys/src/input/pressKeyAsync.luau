local UserInputService = game:GetService("UserInputService")

local inputTiming = require("@root/input/inputTiming")

export type PressKeyOptions = {
	speed: number?,
	isFastForward: boolean?,
}

local function pressKeyAsync(widget: DockWidgetPluginGui, keyCode: Enum.KeyCode, options: PressKeyOptions?)
	local virtualInput = UserInputService:CreateVirtualInput(widget)
	local timing =
		inputTiming.forSpeed(if options then options.speed else nil, if options then options.isFastForward else nil)

	virtualInput:SendKey(true, keyCode, false)
	task.wait(timing.key)
	virtualInput:SendKey(false, keyCode, false)
	task.wait(timing.key)
end

return pressKeyAsync
