local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local Storyteller = require("@pkg/Storyteller")

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local StarterOnboardingView = require("@root/Onboarding/StarterOnboardingView")
local nextLayoutOrder = require("@root/Common/nextLayoutOrder")

local AppMode = FlipbookRuntime.AppMode
local useStorybooks = Storyteller.useStorybooks
local useTokens = Foundation.Hooks.useTokens

local e = React.createElement

local function NoStorySelected(): React.Node
	local tokens = useTokens()
	local flipbookStore = FlipbookStoreContext.use()
	local storybooks = useStorybooks()

	local hasStorybooks = #storybooks.available > 0 or #storybooks.unavailable > 0

	if not hasStorybooks then
		if flipbookStore.story.getMode() == AppMode.PluginWidget then
			return e(StarterOnboardingView)
		end

		return e(Foundation.View, {
			tag = "size-full col bg-surface-200 gap-medium align-y-center align-x-center padding-xlarge",
		}, {
			Icon = e(Foundation.Icon, {
				name = Foundation.Enums.IconName.SquareBooks,
				style = tokens.Color.ActionStandard.Foreground,
				size = Foundation.Enums.IconSize.Large,
				LayoutOrder = nextLayoutOrder(),
			}),

			Title = e(Foundation.Text, {
				tag = "auto-xy text-heading-medium content-emphasis",
				Text = "No storybooks found",
				LayoutOrder = nextLayoutOrder(),
			}),

			Subtitle = e(Foundation.Text, {
				tag = "auto-xy text-body-medium content-muted text-wrap text-align-x-center",
				sizeConstraint = {
					MaxSize = Vector2.new(420, math.huge),
				},
				Text = "Add a .storybook module in Studio, then re-embed Flipbook to preview stories here.",
				LayoutOrder = nextLayoutOrder(),
			}),
		})
	end

	return e(Foundation.View, {
		tag = "size-full col bg-surface-200 gap-medium align-y-center align-x-center",
	}, {
		Icon = e(Foundation.Icon, {
			name = Foundation.Enums.IconName.SquareBooks,
			style = tokens.Color.ActionStandard.Foreground,
			size = Foundation.Enums.IconSize.Large,
			LayoutOrder = nextLayoutOrder(),
		}),

		Message = e(Foundation.Text, {
			tag = "auto-xy text-heading-medium",
			Text = "Select a story to preview it",
			LayoutOrder = nextLayoutOrder(),
		}),
	})
end

return NoStorySelected
