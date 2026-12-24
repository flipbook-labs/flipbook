local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local StoryInspector = require("@root/Inspector/StoryInspector")
local nextLayoutOrder = require("@root/Common/nextLayoutOrder")

local e = React.createElement
local useCallback = React.useCallback
local useState = React.useState

local function StoryInspectorExample(props: { isInspecting: boolean })
	local storyRoot, setStoryRoot = useState<<GuiObject?>>(nil)
	local lastSelected, setLastSelected = useState<<string>>("None")

	local onSelectInstance = useCallback(function(instance: GuiObject, _isAdditive: boolean)
		setLastSelected(`{instance.Name} ({instance.ClassName})`)
	end, {})

	return e(Foundation.View, {
		tag = "size-full col gap-medium padding-large bg-surface-200",
	}, {
		Status = e(Foundation.Text, {
			LayoutOrder = nextLayoutOrder(),
			tag = "auto-xy text-body-small content-muted",
			Text = `Last selected: {lastSelected}`,
		}),

		Canvas = e(Foundation.View, {
			LayoutOrder = nextLayoutOrder(),
			tag = "size-full shrink bg-surface-100 radius-medium stroke-standard stroke-default",
		}, {
			Content = e(Foundation.View, {
				tag = "size-full col gap-medium padding-large",
				ref = setStoryRoot,
			}, {
				Heading = e(Foundation.Text, {
					LayoutOrder = nextLayoutOrder(),
					tag = "auto-xy text-heading-medium content-emphasis",
					Text = "Hover or click any element",
				}),

				Card = e(Foundation.View, {
					LayoutOrder = nextLayoutOrder(),
					tag = "auto-xy col gap-small padding-medium bg-surface-200 radius-medium stroke-standard stroke-default",
				}, {
					CardTitle = e(Foundation.Text, {
						LayoutOrder = nextLayoutOrder(),
						tag = "auto-xy text-title-medium content-emphasis",
						Text = "Nested Card",
					}),

					Actions = e(Foundation.View, {
						LayoutOrder = nextLayoutOrder(),
						tag = "auto-xy row gap-small",
					}, {
						PrimaryButton = e(Foundation.Button, {
							LayoutOrder = nextLayoutOrder(),
							text = "Primary",
							variant = Foundation.Enums.ButtonVariant.Emphasis,
							size = Foundation.Enums.InputSize.Small,
							onActivated = function() end,
						}),

						SecondaryButton = e(Foundation.Button, {
							LayoutOrder = nextLayoutOrder(),
							text = "Secondary",
							variant = Foundation.Enums.ButtonVariant.Standard,
							size = Foundation.Enums.InputSize.Small,
							onActivated = function() end,
						}),
					}),
				}),
			}),

			Inspector = e(StoryInspector, {
				isActive = props.isInspecting,
				storyRoot = storyRoot :: Instance?,
				canSelectInExplorer = false,
				onSelectInstance = onSelectInstance,
			}),
		}),
	})
end

return {
	controls = {
		isInspecting = true,
	},
	story = function(props: { controls: { isInspecting: boolean } })
		return e(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Example = e(StoryInspectorExample, {
				isInspecting = props.controls.isInspecting,
			}),
		})
	end,
}
