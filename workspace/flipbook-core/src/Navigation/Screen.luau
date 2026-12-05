local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")

local AboutView = require("@root/About/AboutView")
local ErrorBoundary = require("@root/Common/ErrorBoundary")
local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local LogsView = require("@root/Logs/LogsView")
local NoStorySelected = require("@root/Storybook/NoStorySelected")
local SettingsView = require("@root/UserSettings/SettingsView")
local StoryError = require("@root/Storybook/StoryError")
local StorySelectionKind = require("@root/Storybook/StorySelectionKind")
local StoryView = require("@root/Storybook/StoryView")
local StorybookError = require("@root/Storybook/StorybookError")

local useMemo = React.useMemo
local useSignalState = ReactCharm.useSignalState

local function Screen()
	local flipbookStore = FlipbookStoreContext.use()
	local currentScreen = useSignalState(flipbookStore.navigation.getCurrentScreen)
	local storySelectionKind = useSignalState(flipbookStore.story.getSelectionKind)
	local unavailableStorybook = useSignalState(flipbookStore.story.getUnavailableStorybook)
	local selectedStory = useSignalState(flipbookStore.story.getSelectedStory)

	local screenElement = useMemo(function(): React.Node
		if currentScreen == "Home" then
			if storySelectionKind == StorySelectionKind.Story then
				return React.createElement(StoryView)
			elseif storySelectionKind == StorySelectionKind.UnavailableStorybook and unavailableStorybook then
				return React.createElement(StorybookError, {
					unavailableStorybook = unavailableStorybook,
				})
			else
				return React.createElement(NoStorySelected)
			end
		elseif currentScreen == "Settings" then
			return React.createElement(SettingsView)
		elseif currentScreen == "About" then
			return React.createElement(AboutView)
		elseif currentScreen == "Logs" then
			return React.createElement(LogsView)
		end
		return nil :: never
	end, { currentScreen, storySelectionKind, unavailableStorybook } :: { unknown })

	--[[
		An error thrown by any screen, including Settings and About, shows in
		the screen's place. The sidebar sits outside this boundary, so it keeps
		working. Without it, the error would reach the boundary around the
		whole app in createFlipbookApp, which replaces all of Flipbook.

		The boundary clears the error when this key changes, which happens
		whenever the screen changes or a different story or storybook is
		selected. The key is an empty table made fresh for each of those
		changes, because `screenElement` alone stays the same when one story
		is swapped for another.
	]]
	local resetKey = useMemo(function()
		return {}
	end, { currentScreen, selectedStory, unavailableStorybook } :: { unknown })

	return React.createElement(ErrorBoundary, {
		resetKey = resetKey,
		fallback = function(problem: string)
			return React.createElement(StoryError, {
				errorMessage = problem,
			})
		end,
	}, {
		Screen = screenElement,
	})
end

return Screen
