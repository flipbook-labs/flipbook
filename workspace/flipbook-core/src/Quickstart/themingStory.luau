local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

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

local function ThemingPreview(props: VirtualStoryRenderProps)
	local isCompact, setIsCompact = useState(false)

	return e(View, {
		tag = "size-full-0 auto-y col align-x-center padding-large",
	}, {
		Card = e(View, {
			tag = "size-full-0 auto-y col gap-medium bg-surface-0 radius-medium padding-xlarge stroke-standard stroke-default",
			sizeConstraint = {
				MaxSize = Vector2.new(480, math.huge),
			},
		}, {
			Title = e(Text, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y text-align-x-left text-heading-small content-emphasis text-wrap",
				Text = "Theme & Color Mode Preview",
			}),

			Subtitle = e(Text, {
				LayoutOrder = 2,
				tag = "size-full-0 auto-y text-align-x-left text-body-medium content-muted text-wrap",
				Text = "Use the Color Mode and Theme dropdowns in the topbar to test light, dark, and themed palettes.",
			}),

			ActiveInfo = e(View, {
				LayoutOrder = 3,
				tag = "size-full-0 auto-y row gap-small wrap",
			}, {
				ModeBadge = e(Badge, {
					LayoutOrder = 1,
					text = `Color mode: {props.colorMode}`,
					variant = BadgeVariant.Contrast,
					size = InputSize.Small,
				}),

				ThemeBadge = e(Badge, {
					LayoutOrder = 2,
					text = `Theme: {props.themeName}`,
					variant = BadgeVariant.Neutral,
					size = InputSize.Small,
				}),
			}),

			Swatches = e(View, {
				LayoutOrder = 4,
				tag = "size-full-0 auto-y row gap-small",
			}, {
				Surface0 = e(View, {
					LayoutOrder = 1,
					tag = {
						["shrink size-full-0 auto-y col gap-xsmall bg-surface-0 radius-small stroke-standard stroke-default"] = true,
						["padding-small"] = isCompact,
						["padding-medium"] = not isCompact,
					},
				}, {
					Label = e(Text, {
						tag = "auto-xy text-caption-medium content-emphasis",
						Text = "Surface 0",
					}),
				}),

				Surface100 = e(View, {
					LayoutOrder = 2,
					tag = {
						["shrink size-full-0 auto-y col gap-xsmall bg-surface-100 radius-small stroke-standard stroke-default"] = true,
						["padding-small"] = isCompact,
						["padding-medium"] = not isCompact,
					},
				}, {
					Label = e(Text, {
						tag = "auto-xy text-caption-medium content-emphasis",
						Text = "Surface 100",
					}),
				}),

				Surface200 = e(View, {
					LayoutOrder = 3,
					tag = {
						["shrink size-full-0 auto-y col gap-xsmall bg-surface-200 radius-small stroke-standard stroke-default"] = true,
						["padding-small"] = isCompact,
						["padding-medium"] = not isCompact,
					},
				}, {
					Label = e(Text, {
						tag = "auto-xy text-caption-medium content-emphasis",
						Text = "Surface 200",
					}),
				}),
			}),

			ToggleDensity = e(Button, {
				LayoutOrder = 5,
				text = if isCompact then "Switch to comfortable density" else "Switch to compact density",
				variant = ButtonVariant.Standard,
				size = ButtonSize.Small,
				onActivated = function()
					setIsCompact(function(prev)
						return not prev
					end)
				end,
			}),
		}),
	})
end

local themingStory: VirtualStoryDefinition = {
	id = "quickstart-theming",
	name = "2. Themes & Color Modes",
	summary = "Switch Color Mode or Theme in the topbar to see how surfaces and text tokens adapt.",
	journeys = {
		toggleDensity = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.expectText("Theme & Color Mode Preview")
				j.clickText("Switch to compact density")
				j.expectText("Switch to comfortable density")
			end,
		}),
	},
	render = function(props: VirtualStoryRenderProps)
		return e(ThemingPreview, props)
	end,
}

return themingStory
