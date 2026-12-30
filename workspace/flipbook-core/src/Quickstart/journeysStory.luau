local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local Storyteller = require("@pkg/Storyteller")

local types = require("@root/Quickstart/types")

local Button = Foundation.Button
local ButtonSize = Foundation.Enums.ButtonSize
local ButtonVariant = Foundation.Enums.ButtonVariant
local Text = Foundation.Text
local View = Foundation.View

local e = React.createElement
local useState = React.useState

type VirtualStoryDefinition = types.VirtualStoryDefinition
type VirtualStoryRenderProps = types.VirtualStoryRenderProps

local function JourneysPreview(props: VirtualStoryRenderProps)
	local count, setCount = useState(0)
	local isComplete, setIsComplete = useState(false)

	local initialName = if typeof(props.controls.greetingTarget) == "string"
		then props.controls.greetingTarget
		else "Creator"

	return e(View, {
		tag = "size-full-0 auto-y col align-x-center padding-large",
	}, {
		Card = e(View, {
			tag = "size-full-0 auto-y col gap-medium bg-surface-0 radius-medium padding-xlarge stroke-standard stroke-default",
			sizeConstraint = {
				MaxSize = Vector2.new(440, math.huge),
			},
		}, {
			Title = e(Text, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y text-align-x-left text-heading-small content-emphasis text-wrap",
				Text = `Hello, {initialName}!`,
			}),

			Description = e(Text, {
				LayoutOrder = 2,
				tag = "size-full-0 auto-y text-align-x-left text-body-medium content-muted text-wrap",
				Text = "Open the Journeys tab below and press Play to watch Flipbook click through this story automatically.",
			}),

			Status = e(Text, {
				LayoutOrder = 3,
				tag = "size-full-0 auto-y text-align-x-left text-title-small content-default",
				Text = if isComplete then `Journey complete ({count} clicks)` else `Clicks recorded: {count}`,
			}),

			Buttons = e(View, {
				LayoutOrder = 4,
				tag = "size-full-0 auto-y row gap-small",
			}, {
				RecordClick = e(Button, {
					LayoutOrder = 1,
					text = "Record click",
					variant = ButtonVariant.Emphasis,
					size = ButtonSize.Small,
					onActivated = function()
						setCount(function(prev)
							return prev + 1
						end)
					end,
				}),

				MarkDone = e(Button, {
					LayoutOrder = 2,
					text = "Mark done",
					variant = ButtonVariant.Standard,
					size = ButtonSize.Small,
					onActivated = function()
						setIsComplete(true)
					end,
				}),

				Reset = e(Button, {
					LayoutOrder = 3,
					text = "Reset",
					variant = ButtonVariant.Subtle,
					size = ButtonSize.Small,
					onActivated = function()
						setCount(0)
						setIsComplete(false)
					end,
				}),
			}),
		}),
	})
end

local controlsSchema: Storyteller.StoryControlsSchema = {
	greetingTarget = Storyteller.createStringControl("Creator"),
}

local journeysStory: VirtualStoryDefinition = {
	id = "quickstart-journeys",
	name = "3. Story Journeys",
	summary = "Stories can declare interactive journeys that replay real clicks, control edits, and assertions.",
	controls = controlsSchema,
	journeys = {
		walkthrough = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.expectText("Hello, Creator!")
				j.clickText("Record click")
				j.clickText("Record click")
				j.expectText("Clicks recorded: 2")

				j.setControl("greetingTarget", "Flipbook")
				j.expectText("Hello, Flipbook!")

				j.clickText("Mark done")
				j.expectText("Journey complete (2 clicks)")
			end,
		}),
	},
	render = function(props: VirtualStoryRenderProps)
		return e(JourneysPreview, props)
	end,
}

return journeysStory
