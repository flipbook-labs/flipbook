local Selection = game:GetService("Selection")

local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Storyteller = require("@pkg/Storyteller")

local PluginStore = require("@root/Plugin/PluginStore")
local StoryError = require("@root/Storybook/StoryError")

local e = React.createElement
local useCallback = React.useCallback
local useSignalState = ReactCharm.useSignalState

type UnavailableStorybook = Storyteller.UnavailableStorybook

export type Props = {
	unavailableStorybook: UnavailableStorybook,
	layoutOrder: number?,
}

local function StorybookError(props: Props)
	local pluginStore = useSignalState(PluginStore.get)
	local plugin = useSignalState(pluginStore.getPlugin)
	local storybookSource = props.unavailableStorybook.storybook.source

	local onOpenScript = useCallback(function(lineNumber: number?)
		if plugin then
			pcall(function()
				Selection:Set({ storybookSource })
			end)
			plugin:OpenScript(storybookSource, lineNumber)
		end
	end, { plugin, storybookSource } :: { unknown })

	return e(StoryError, {
		LayoutOrder = props.layoutOrder,
		title = `Failed to load {props.unavailableStorybook.storybook.name}`,
		errorMessage = props.unavailableStorybook.problem,
		storyModule = storybookSource,
		sourceTitle = "Storybook Source",
		onOpenScript = if plugin then onOpenScript else nil,
	})
end

return StorybookError
