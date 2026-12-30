local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Storyteller = require("@pkg/Storyteller")

local AchievementsStore = require("@root/Wayfinding/AchievementsStore")
local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local OnboardingContextMode = require("@root/Wayfinding/OnboardingContextMode")
local WayfindingTargetKind = require("@root/Wayfinding/WayfindingTargetKind")
local achievements = require("@root/Wayfinding/achievements")
local createAchievementsStore = require("@root/Wayfinding/createAchievementsStore")
local navigationEnums = require("@root/Navigation/enums")
local resolveOnboardingContext = require("@root/Wayfinding/resolveOnboardingContext")
local types = require("@root/Wayfinding/types")

local AppMode = FlipbookRuntime.AppMode
local Badge = Foundation.Badge
local BadgeVariant = Foundation.Enums.BadgeVariant
local Divider = Foundation.Divider
local Icon = Foundation.Icon
local IconButton = Foundation.IconButton
local IconName = Foundation.Enums.IconName
local IconSize = Foundation.Enums.IconSize
local InputSize = Foundation.Enums.InputSize
local Text = Foundation.Text
local View = Foundation.View

local useTokens = Foundation.Hooks.useTokens

local e = React.createElement
local useCallback = React.useCallback
local useSignalState = ReactCharm.useSignalState
local useState = React.useState
local useStorybooks = Storyteller.useStorybooks

type AchievementDefinition = types.AchievementDefinition
type AchievementsStoreType = createAchievementsStore.AchievementsStore

export type Props = {
	layoutOrder: number?,
	achievementsStore: AchievementsStoreType?,
	hasStorybooksOverride: boolean?,
	isFamiliarOverride: boolean?,
	onNavigateAchievement: ((achievement: AchievementDefinition) -> ())?,
}

local function findFirstStoryInPlace(
	storybooks: { Storyteller.LoadedStorybook }
): (ModuleScript?, Storyteller.LoadedStorybook?)
	for _, storybook in storybooks do
		local modules = Storyteller.findStoryModulesForStorybook(storybook)
		if #modules > 0 then
			return modules[1], storybook
		end
	end
	return nil, nil
end

local function GettingStartedChecklist(props: Props): React.Node?
	local tokens = useTokens()
	local flipbookStore = FlipbookStoreContext.use()
	local defaultAchievementsStore = useSignalState(AchievementsStore.get)
	local store = props.achievementsStore or defaultAchievementsStore
	local storybooks = useStorybooks()

	local completed = useSignalState(store.getCompleted)
	local completedCount = useSignalState(store.getCompletedCount)
	local isDismissed = useSignalState(store.getIsChecklistDismissed)
	local isFamiliarFromStore = useSignalState(store.getIsFamiliarUser)
	local isCollapsed, setIsCollapsed = useState(false)

	local hasStorybooks = if props.hasStorybooksOverride ~= nil
		then props.hasStorybooksOverride
		else #storybooks.available > 0
	local isFamiliarUser = if props.isFamiliarOverride ~= nil then props.isFamiliarOverride else isFamiliarFromStore

	local context = resolveOnboardingContext({
		hasStorybooks = hasStorybooks,
		isFamiliarUser = isFamiliarUser,
	})

	local onSelectAchievement = useCallback(function(achievement: AchievementDefinition)
		if props.onNavigateAchievement ~= nil then
			props.onNavigateAchievement(achievement)
			return
		end

		if
			achievement.targetKind == WayfindingTargetKind.Settings
			or achievement.targetKind == WayfindingTargetKind.ThemeSettings
		then
			flipbookStore.navigation.navigateTo(navigationEnums.Screen.Settings)
		elseif achievement.targetKind == WayfindingTargetKind.Story then
			flipbookStore.navigation.navigateTo(navigationEnums.Screen.Home)
			if flipbookStore.story.getSelectedStory() == nil then
				local firstModule, firstStorybook = findFirstStoryInPlace(storybooks.available)
				if firstModule ~= nil then
					flipbookStore.openStory(firstModule, firstStorybook)
				end
			end
		elseif achievement.targetKind == WayfindingTargetKind.ControlsTab then
			flipbookStore.navigation.navigateTo(navigationEnums.Screen.Home)
			if flipbookStore.story.getSelectedStory() == nil then
				local firstModule, firstStorybook = findFirstStoryInPlace(storybooks.available)
				if firstModule ~= nil then
					flipbookStore.openStory(firstModule, firstStorybook)
				end
			end
			flipbookStore.story.requestBottomPanelTab("controls")
		elseif achievement.targetKind == WayfindingTargetKind.JourneysTab then
			flipbookStore.navigation.navigateTo(navigationEnums.Screen.Home)
			if flipbookStore.story.getSelectedStory() == nil then
				local firstModule, firstStorybook = findFirstStoryInPlace(storybooks.available)
				if firstModule ~= nil then
					flipbookStore.openStory(firstModule, firstStorybook)
				end
			end
			flipbookStore.story.requestBottomPanelTab("journeys")
		end
	end, { props.onNavigateAchievement, flipbookStore, storybooks.available } :: { unknown })

	if flipbookStore.story.getMode() == AppMode.EmbeddedClient then
		return nil
	end

	if isDismissed then
		return nil
	end

	if context.mode == OnboardingContextMode.ReturningUserExistingCodebase then
		return nil
	end

	if context.shouldShowConciseEmptySetup then
		return e(View, {
			LayoutOrder = props.layoutOrder,
			tag = "size-full-0 auto-y col bg-surface-100",
		}, {
			TopDivider = e(Divider, {
				LayoutOrder = 1,
			}),

			Body = e(View, {
				LayoutOrder = 2,
				tag = "size-full-0 auto-y col gap-xsmall padding-medium",
			}, {
				Header = e(View, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y row align-y-center flex-x-between gap-small",
				}, {
					Title = e(Text, {
						LayoutOrder = 1,
						tag = "size-full-0 auto-y shrink text-align-x-left text-title-small content-emphasis",
						Text = "No storybooks in this place",
					}),

					Dismiss = e(IconButton, {
						LayoutOrder = 2,
						icon = IconName.X,
						size = InputSize.XSmall,
						onActivated = store.dismissChecklist,
					}),
				}),

				Hint = e(Text, {
					LayoutOrder = 2,
					tag = "size-full-0 auto-y text-align-x-left text-caption-medium content-muted text-wrap",
					Text = "Add a .storybook module or sync with Rojo to browse stories here.",
				}),
			}),
		})
	end

	local totalCount = store.getTotalCount()
	local rows: { [string]: React.Node } = {}

	for index, achievement in achievements do
		local isDone = completed[achievement.id] == true
		rows[`Achievement_{achievement.id}`] = e(View, {
			LayoutOrder = index,
			tag = "size-full-0 auto-y row align-y-center gap-small padding-x-small padding-y-xsmall radius-small",
			onActivated = if not isDone
				then function()
					onSelectAchievement(achievement)
				end
				else nil,
		}, {
			StatusIcon = e(Icon, {
				LayoutOrder = 1,
				name = if isDone then IconName.CircleCheck else IconName.CircleOutline,
				size = IconSize.Small,
				style = if isDone then tokens.Color.System.Success else tokens.Color.Content.Muted,
			}),

			Label = e(Text, {
				LayoutOrder = 2,
				tag = {
					["size-full-0 auto-y shrink text-align-x-left text-caption-medium text-wrap"] = true,
					["content-muted"] = isDone,
					["content-default"] = not isDone,
				},
				Text = achievement.title,
			}),
		})
	end

	return e(View, {
		LayoutOrder = props.layoutOrder,
		tag = "size-full-0 auto-y col bg-surface-100",
	}, {
		TopDivider = e(Divider, {
			LayoutOrder = 1,
		}),

		Card = e(View, {
			LayoutOrder = 2,
			tag = "size-full-0 auto-y col gap-small padding-medium",
		}, {
			Header = e(View, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y row align-y-center flex-x-between gap-small",
			}, {
				TitleGroup = e(View, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y shrink row align-y-center gap-small",
				}, {
					Title = e(Text, {
						LayoutOrder = 1,
						tag = "auto-xy text-title-small content-emphasis",
						Text = "Getting Started",
					}),

					Progress = e(Badge, {
						LayoutOrder = 2,
						text = `{completedCount}/{totalCount}`,
						variant = if completedCount >= totalCount then BadgeVariant.Success else BadgeVariant.Neutral,
						size = InputSize.Small,
					}),
				}),

				Controls = e(View, {
					LayoutOrder = 2,
					tag = "auto-xy row align-y-center gap-xsmall",
				}, {
					Collapse = e(IconButton, {
						LayoutOrder = 1,
						icon = if isCollapsed then IconName.ChevronSmallUp else IconName.ChevronSmallDown,
						size = InputSize.XSmall,
						onActivated = function()
							setIsCollapsed(function(prev)
								return not prev
							end)
						end,
					}),

					Dismiss = e(IconButton, {
						LayoutOrder = 2,
						icon = IconName.X,
						size = InputSize.XSmall,
						onActivated = store.dismissChecklist,
					}),
				}),
			}),

			ContextNote = if not isCollapsed and context.shouldPrioritizeTeamStories
				then e(Text, {
					LayoutOrder = 2,
					tag = "size-full-0 auto-y text-align-x-left text-caption-small content-muted text-wrap",
					Text = "Pick any team story above, or click a step below to jump straight there.",
				})
				else nil,

			List = if not isCollapsed
				then e(View, {
					LayoutOrder = 3,
					tag = "size-full-0 auto-y col gap-xsmall",
				}, rows)
				else nil,
		}),
	})
end

return React.memo(GettingStartedChecklist)
