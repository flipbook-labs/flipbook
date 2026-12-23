local React = require("@pkg/React")
local Storyteller = require("@pkg/Storyteller")

local StoryError = require("@root/Storybook/StoryError")
local openScriptDocument = require("@root/Storybook/openScriptDocument")

local e = React.createElement
local useCallback = React.useCallback

type UnavailableStorybook = Storyteller.UnavailableStorybook

export type Props = {
	unavailableStorybook: UnavailableStorybook,
	layoutOrder: number?,
	canOpenScript: boolean?,
}

local function StorybookError(props: Props)
	local storybookSource = props.unavailableStorybook.storybook.source

	local onOpenScript = useCallback(function()
		openScriptDocument(storybookSource)
	end, { storybookSource } :: { unknown })

	return e(StoryError, {
		LayoutOrder = props.layoutOrder,
		title = `Failed to load {props.unavailableStorybook.storybook.name}`,
		errorMessage = props.unavailableStorybook.problem,
		storyModule = storybookSource,
		sourceTitle = "Storybook Source",
		onOpenScript = if props.canOpenScript ~= false then onOpenScript else nil,
	})
end

return StorybookError
