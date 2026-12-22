local UserInputService = game:GetService("UserInputService")

local clickAsync = require("@root/input/clickAsync")
local inputTiming = require("@root/input/inputTiming")
local pressKeyAsync = require("@root/input/pressKeyAsync")

export type TypeOptions = {
	speed: number?,
	isFastForward: boolean?,
}

--[[
	Replaces the text in a TextBox inside a plugin widget using real virtual
	input: clicks to focus, moves to the end, deletes existing characters with
	Backspace, then sends `text`.
]]
local function typeAsync(widget: DockWidgetPluginGui, target: TextBox, text: string, options: TypeOptions?)
	local virtualInput = UserInputService:CreateVirtualInput(widget)
	local timing =
		inputTiming.forSpeed(if options then options.speed else nil, if options then options.isFastForward else nil)

	clickAsync(widget, target, options)
	if not target:IsFocused() then
		error(`clicking {target:GetFullName()} didn't focus it`)
	end

	pressKeyAsync(widget, Enum.KeyCode.End, options)
	for _ = 1, utf8.len(target.Text) or #target.Text do
		pressKeyAsync(widget, Enum.KeyCode.Backspace, options)
	end

	virtualInput:SendTextInput(text)
	task.wait(timing.key)
end

return typeAsync
