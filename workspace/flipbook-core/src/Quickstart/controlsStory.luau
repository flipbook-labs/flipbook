local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local Storyteller = require("@pkg/Storyteller")

local types = require("@root/Quickstart/types")

local Badge = Foundation.Badge
local BadgeVariant = Foundation.Enums.BadgeVariant
local Button = Foundation.Button
local ButtonSize = Foundation.Enums.ButtonSize
local ButtonVariant = Foundation.Enums.ButtonVariant
local InputSize = Foundation.Enums.InputSize
local Text = Foundation.Text
local View = Foundation.View

local e = React.createElement
local useState = React.useState

type VirtualStoryDefinition = types.VirtualStoryDefinition
type VirtualStoryRenderProps = types.VirtualStoryRenderProps

local function ControlsPreview(props: VirtualStoryRenderProps)
	local clicks, setClicks = useState(0)

	local heading = if typeof(props.controls.heading) == "string" then props.controls.heading else "Welcome to Flipbook"
	local badgeText = if typeof(props.controls.badgeText) == "string" then props.controls.badgeText else "Live Preview"
	local isHighlighted = if typeof(props.controls.isHighlighted) == "boolean"
		then props.controls.isHighlighted
		else true
	local step = if typeof(props.controls.step) == "number" then props.controls.step else 1

	return e(View, {
		tag = "size-full-0 auto-y col align-x-center padding-large",
	}, {
		Card = e(View, {
			tag = {
				["size-full-0 auto-y col gap-medium radius-medium padding-xlarge stroke-standard"] = true,
				["bg-surface-0 stroke-system-emphasis"] = isHighlighted,
				["bg-surface-100 stroke-default"] = not isHighlighted,
			},
			sizeConstraint = {
				MaxSize = Vector2.new(440, math.huge),
			},
		}, {
			Header = e(View, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y row align-y-center flex-x-between gap-small",
			}, {
				Title = e(Text, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y shrink text-align-x-left text-heading-small content-emphasis text-wrap",
					Text = heading,
				}),

				Badge = e(Badge, {
					LayoutOrder = 2,
					text = badgeText,
					variant = if isHighlighted then BadgeVariant.Success else BadgeVariant.Neutral,
					size = InputSize.Small,
				}),
			}),

			Hint = e(Text, {
				LayoutOrder = 2,
				tag = "size-full-0 auto-y text-align-x-left text-body-medium content-muted text-wrap",
				Text = "Edit any value in the Controls tab below to update this component live without touching your place.",
			}),

			Counter = e(Text, {
				LayoutOrder = 3,
				tag = "size-full-0 auto-y text-align-x-left text-title-small content-default",
				Text = `Preview score: {clicks} (step +{step})`,
			}),

			Actions = e(View, {
				LayoutOrder = 4,
				tag = "size-full-0 auto-y row gap-small",
			}, {
				Increment = e(Button, {
					LayoutOrder = 1,
					text = "Add step",
					variant = ButtonVariant.Emphasis,
					size = ButtonSize.Small,
					onActivated = function()
						setClicks(function(prev)
							return prev + step
						end)
					end,
				}),

				Reset = e(Button, {
					LayoutOrder = 2,
					text = "Reset score",
					variant = ButtonVariant.Standard,
					size = ButtonSize.Small,
					onActivated = function()
						setClicks(0)
					end,
				}),
			}),
		}),
	})
end

local controlsSchema: Storyteller.StoryControlsSchema = {
	heading = Storyteller.createStringControl("Welcome to Flipbook"),
	badgeText = Storyteller.createStringControl("Live Preview"),
	isHighlighted = Storyteller.createBooleanControl(true),
	step = Storyteller.createNumberControl(1, NumberRange.new(1, 10), 1),
}

local controlsStory: VirtualStoryDefinition = {
	id = "quickstart-controls",
	name = "1. Live Controls",
	summary = "Change values in the Controls panel below to inspect different component states in real time.",
	controls = controlsSchema,
	journeys = {
		tweakControls = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.expectText("Welcome to Flipbook")
				j.clickText("Add step")
				j.expectText("Preview score: 1 (step +1)")

				j.setControl("step", 5)
				j.clickText("Add step")
				j.expectText("Preview score: 6 (step +5)")

				j.setControl("heading", "Ready to build")
				j.expectText("Ready to build")
			end,
		}),
	},
	render = function(props: VirtualStoryRenderProps)
		return e(ControlsPreview, props)
	end,
}

return controlsStory
