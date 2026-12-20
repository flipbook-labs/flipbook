local UserInputService = game:GetService("UserInputService")

local clickAsync = require("./clickAsync")
local inputTiming = require("./inputTiming")

local function sendKey(virtualInput: VirtualInput, keyCode: Enum.KeyCode)
	virtualInput:SendKey(true, keyCode, false)
	task.wait(inputTiming.key)
	virtualInput:SendKey(false, keyCode, false)
	task.wait(inputTiming.key)
end

--[[
	Replaces the text in a TextBox inside a plugin widget, using real input the
	way a person would. It clicks the TextBox to focus it, moves to the end,
	deletes what's there with Backspace, then types `text`.

	Each key press reaches the TextBox as its own event, so anything listening
	to its text sees every change along the way, not only the final text.
]]
local function typeAsync(widget: DockWidgetPluginGui, target: TextBox, text: string)
	local virtualInput = UserInputService:CreateVirtualInput(widget)
	if not virtualInput then
		error("Studio can't send virtual input here")
	end

	clickAsync(widget, target)
	if not target:IsFocused() then
		error(`clicking {target:GetFullName()} didn't focus it`)
	end

	sendKey(virtualInput, Enum.KeyCode.End)
	for _ = 1, utf8.len(target.Text) or #target.Text do
		sendKey(virtualInput, Enum.KeyCode.Backspace)
	end

	virtualInput:SendTextInput(text)
	task.wait(inputTiming.key)
end

return typeAsync
