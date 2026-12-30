local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local Storyteller = require("@pkg/Storyteller")

local StoryBottomPanel = require("@root/Storybook/StoryBottomPanel")
local StoryProblemNotice = require("@root/Storybook/StoryProblemNotice")

local Divider = Foundation.Divider
local Text = Foundation.Text
local View = Foundation.View

local e = React.createElement

type StoryJourneys = FlipbookJourneys.StoryJourneys

export type Props = {
	title: string,
	summary: string?,
	problem: string?,
	controlsSchema: Storyteller.StoryControlsSchema?,
	journeys: StoryJourneys?,
	storyKey: unknown,
	onResetStory: () -> (),
	children: React.Node?,
}

local function StoryCanvas(props: Props): React.Node
	local hasControls = props.controlsSchema ~= nil and next(props.controlsSchema) ~= nil
	local hasJourneys = props.journeys ~= nil and next(props.journeys) ~= nil
	local hasBottomPanel = hasControls or hasJourneys

	return e(View, {
		tag = "col size-full",
	}, {
		Info = e(View, {
			LayoutOrder = 1,
			tag = "auto-y col gap-small padding-large size-full-0",
		}, {
			Title = e(Text, {
				LayoutOrder = 1,
				Text = props.title,
				tag = {
					["auto-y content-emphasis size-full-0"] = true,
					["text-align-x-left text-align-y-top text-heading-large text-wrap"] = true,
				},
			}),

			Summary = props.summary ~= nil and e(Text, {
				LayoutOrder = 2,
				Text = props.summary,
				sizeConstraint = { MaxSize = Vector2.new(600, math.huge) },
				tag = "auto-y size-full-0 text-align-x-left text-align-y-top text-body-medium text-wrap",
			}),
		}),

		Divider = e(Divider, {
			LayoutOrder = 2,
		}),

		Preview = e(View, {
			LayoutOrder = 3,
			tag = "shrink size-full",
		}, {
			Content = e(React.Fragment, nil, props.children),

			Problem = props.problem ~= nil and e(StoryProblemNotice, {
				problem = props.problem,
			}),
		}),

		BottomPanel = hasBottomPanel and e(StoryBottomPanel, {
			LayoutOrder = 4,
			controlsSchema = props.controlsSchema,
			journeys = props.journeys,
			storyKey = props.storyKey,
			onResetStory = props.onResetStory,
		}),
	})
end

return React.memo(StoryCanvas)
