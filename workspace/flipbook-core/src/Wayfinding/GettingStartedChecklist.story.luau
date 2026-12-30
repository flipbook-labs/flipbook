local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local GettingStartedChecklist = require("./GettingStartedChecklist")
local MockPlugin = require("@root/Testing/MockPlugin")
local createAchievementsStore = require("./createAchievementsStore")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local resolveOnboardingContext = require("./resolveOnboardingContext")
local types = require("./types")

local AppMode = FlipbookRuntime.AppMode
local Button = Foundation.Button
local ButtonSize = Foundation.Enums.ButtonSize
local ButtonVariant = Foundation.Enums.ButtonVariant
local Divider = Foundation.Divider
local Text = Foundation.Text
local View = Foundation.View

local e = React.createElement
local useCallback = React.useCallback
local useMemo = React.useMemo
local useSignalState = ReactCharm.useSignalState
local useState = React.useState

type AchievementDefinition = types.AchievementDefinition

type HarnessProps = {
	hasStorybooks: boolean,
	simulateReturningUser: boolean,
	colorMode: Foundation.ColorMode?,
	themeName: Foundation.ThemeName?,
	overlayGui: GuiBase2d?,
}

local function ChecklistStoryHarness(props: HarnessProps)
	local lastTarget, setLastTarget = useState("Click any unchecked item to navigate")

	local plugin, flipbookStore, achievementsStore = useMemo(function()
		local mockPlugin = MockPlugin.new()
		local createdStore = createFlipbookStore({
			mode = AppMode.PluginWidget,
			plugin = mockPlugin,
		})
		local createdAchievements = createAchievementsStore({
			getPlugin = function()
				return mockPlugin
			end,
		})
		return mockPlugin, createdStore, createdAchievements
	end, {})

	local isFamiliarFromStore = useSignalState(achievementsStore.getIsFamiliarUser)
	local isDismissed = useSignalState(achievementsStore.getIsChecklistDismissed)
	local isFamiliar = props.simulateReturningUser or isFamiliarFromStore

	local context = resolveOnboardingContext({
		hasStorybooks = props.hasStorybooks,
		isFamiliarUser = isFamiliar,
	})

	local onNavigateAchievement = useCallback(function(achievement: AchievementDefinition)
		setLastTarget(`Navigated to {achievement.targetKind}: {achievement.title}`)
		achievementsStore.markCompleted(achievement.id)
	end, { achievementsStore })

	return e(ContextProviders, {
		plugin = plugin,
		store = flipbookStore,
		colorMode = props.colorMode,
		themeName = props.themeName,
		overlayGui = props.overlayGui,
	}, {
		Root = e(View, {
			tag = "size-full row bg-surface-200",
		}, {
			SidebarColumn = e(View, {
				LayoutOrder = 1,
				Size = UDim2.new(0, 260, 1, 0),
				tag = "col bg-surface-0",
			}, {
				StoriesArea = e(View, {
					LayoutOrder = 1,
					tag = "size-full shrink col gap-small padding-medium",
				}, {
					Heading = e(Text, {
						LayoutOrder = 1,
						tag = "size-full-0 auto-y text-align-x-left text-title-small content-emphasis",
						Text = if props.hasStorybooks then "Team Storybooks" else "Sidebar (empty place)",
					}),

					StoryList = e(Text, {
						LayoutOrder = 2,
						tag = "size-full-0 auto-y text-align-x-left text-body-small content-muted text-wrap",
						Text = if props.hasStorybooks
							then "DesignSystem / Button.story\nDesignSystem / Card.story"
							else "No storybooks discovered yet.",
					}),
				}),

				Checklist = e(GettingStartedChecklist, {
					layoutOrder = 2,
					achievementsStore = achievementsStore,
					hasStorybooksOverride = props.hasStorybooks,
					isFamiliarOverride = isFamiliar,
					onNavigateAchievement = onNavigateAchievement,
				}),
			}),

			VerticalDivider = e(Divider, {
				LayoutOrder = 2,
				orientation = Foundation.Enums.Orientation.Vertical,
			}),

			MainArea = e(View, {
				LayoutOrder = 3,
				tag = "size-full shrink col gap-medium padding-xlarge",
			}, {
				ModeLabel = e(Text, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y text-align-x-left text-heading-small content-emphasis",
					Text = `Context: {context.mode}`,
				}),

				TargetLabel = e(Text, {
					LayoutOrder = 2,
					tag = "size-full-0 auto-y text-align-x-left text-body-medium content-muted text-wrap",
					Text = lastTarget,
				}),

				ControlsRow = e(View, {
					LayoutOrder = 3,
					tag = "size-full-0 auto-y row gap-small",
				}, {
					Reopen = e(Button, {
						LayoutOrder = 1,
						text = if isDismissed then "Show Getting Started" else "Dismiss Getting Started",
						variant = ButtonVariant.Standard,
						size = ButtonSize.Small,
						onActivated = function()
							if isDismissed then
								achievementsStore.showChecklist()
							else
								achievementsStore.dismissChecklist()
							end
						end,
					}),

					Reset = e(Button, {
						LayoutOrder = 2,
						text = "Reset progress",
						variant = ButtonVariant.Subtle,
						size = ButtonSize.Small,
						onActivated = achievementsStore.reset,
					}),
				}),
			}),
		}),
	})
end

return {
	summary = "Persistent Getting Started checklist and 2x2 familiarity x place-state wayfinding matrix.",
	react = React,
	reactRoblox = ReactRoblox,
	controls = {
		hasStorybooks = true,
		simulateReturningUser = false,
	},
	story = function(props: {
		controls: {
			hasStorybooks: boolean,
			simulateReturningUser: boolean,
		},
		colorMode: Foundation.ColorMode?,
		themeName: Foundation.ThemeName?,
		container: GuiBase2d?,
	})
		return e(ChecklistStoryHarness, {
			hasStorybooks = props.controls.hasStorybooks,
			simulateReturningUser = props.controls.simulateReturningUser,
			colorMode = props.colorMode,
			themeName = props.themeName,
			overlayGui = props.container,
		})
	end,
	journeys = {
		completeChecklistByWayfinding = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.expectText("Context: NewUserExistingCodebase")
				j.expectText("Getting Started")
				j.expectText("0/5")

				j.clickText("Open a story")
				j.expectText("Navigated to Story: Open a story")
				j.expectText("1/5")

				j.clickText("Try story controls")
				j.expectText("Navigated to ControlsTab: Try story controls")
				j.expectText("2/5")

				j.clickText("Explore Settings")
				j.expectText("Navigated to Settings: Explore Settings")
				j.expectText("Context: ReturningUserExistingCodebase")
				j.expectTextGone("Getting Started")
			end,
		}),

		matrix2x2Adaptation = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.expectText("Context: NewUserExistingCodebase")
				j.expectText("Getting Started")

				j.setControl("hasStorybooks", false)
				j.expectText("Context: NewUserEmptyPlace")
				j.expectText("Getting Started")

				j.setControl("simulateReturningUser", true)
				j.expectText("Context: ReturningUserEmptyPlace")
				j.expectText("No storybooks in this place")
				j.expectTextGone("Getting Started")

				j.setControl("hasStorybooks", true)
				j.expectText("Context: ReturningUserExistingCodebase")
				j.expectTextGone("No storybooks in this place")
			end,
		}),

		dismissAndReopen = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.expectText("Getting Started")
				j.clickText("Dismiss Getting Started")
				j.expectTextGone("Getting Started")
				j.expectText("Show Getting Started")

				j.clickText("Show Getting Started")
				j.expectText("Getting Started")
			end,
		}),
	},
}
