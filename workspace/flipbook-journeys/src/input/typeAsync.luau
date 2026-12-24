local UserInputService = game:GetService("UserInputService")

local clickAsync = require("@root/input/clickAsync")
local inputFeed = require("@root/input/inputFeed")
local inputTiming = require("@root/input/inputTiming")
local pressKeyAsync = require("@root/input/pressKeyAsync")

export type TypeOptions = {
	speed: number?,
	isFastForward: boolean?,
	isCancelled: (() -> boolean)?,
}

--[[
	Replaces the text in a TextBox inside a plugin widget using real virtual
	input: clicks to focus, moves to the end, deletes existing characters with
	Backspace, then sends `text`.
]]
local function typeAsync(widget: LayerCollector, target: TextBox, text: string, options: TypeOptions?)
	local isCancelled = if options then options.isCancelled else nil
	if isCancelled and isCancelled() then
		return
	end

	local virtualInput = UserInputService:CreateVirtualInput(widget)
	local timing =
		inputTiming.forSpeed(if options then options.speed else nil, if options then options.isFastForward else nil)

	clickAsync(widget, target, options)
	if isCancelled and isCancelled() then
		return
	end
	if not target:IsFocused() then
		error(`clicking {target:GetFullName()} didn't focus it`)
	end

	pressKeyAsync(widget, Enum.KeyCode.End, options)
	for _ = 1, utf8.len(target.Text) or #target.Text do
		if isCancelled and isCancelled() then
			return
		end
		pressKeyAsync(widget, Enum.KeyCode.Backspace, options)
	end

	if isCancelled and isCancelled() then
		return
	end
	inputFeed.pushText(widget, text, options)
	virtualInput:SendTextInput(text)
	inputTiming.waitAsync(timing.key, isCancelled)
end

return typeAsync
