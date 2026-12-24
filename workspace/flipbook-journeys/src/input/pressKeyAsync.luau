local UserInputService = game:GetService("UserInputService")

local inputFeed = require("@root/input/inputFeed")
local inputTiming = require("@root/input/inputTiming")

export type PressKeyOptions = {
	speed: number?,
	isFastForward: boolean?,
	isCancelled: (() -> boolean)?,
}

local function pressKeyAsync(widget: LayerCollector, keyCode: Enum.KeyCode, options: PressKeyOptions?)
	local isCancelled = if options then options.isCancelled else nil
	if isCancelled and isCancelled() then
		return
	end

	local virtualInput = UserInputService:CreateVirtualInput(widget)
	local timing =
		inputTiming.forSpeed(if options then options.speed else nil, if options then options.isFastForward else nil)

	inputFeed.pushKey(widget, keyCode, options)
	virtualInput:SendKey(true, keyCode, false)
	local completedPress = inputTiming.waitAsync(timing.key, isCancelled)
	virtualInput:SendKey(false, keyCode, false)
	if not completedPress then
		return
	end
	inputTiming.waitAsync(timing.key, isCancelled)
end

return pressKeyAsync
