local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")
local Storyteller = require("@pkg/Storyteller")

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local StarterOnboardingView = require("./StarterOnboardingView")
local UiFramework = require("./UiFramework")
local WorkflowMode = require("./WorkflowMode")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local types = require("./types")

local AppMode = FlipbookRuntime.AppMode
local Divider = Foundation.Divider
local Text = Foundation.Text
local View = Foundation.View

local e = React.createElement
local useCallback = React.useCallback
local useEffect = React.useEffect
local useMemo = React.useMemo
local useState = React.useState

type CreateStarterStorybookResult = types.CreateStarterStorybookResult
type UiFrameworkType = types.UiFramework
type WorkflowModeType = types.WorkflowMode

type HarnessProps = {
	workflow: WorkflowModeType,
	framework: UiFrameworkType,
	hasDetectedPackages: boolean,
	colorMode: Foundation.ColorMode?,
	themeName: Foundation.ThemeName?,
	overlayGui: GuiBase2d?,
}

local function createPackageFixture(parent: Instance): Folder
	local packages = Instance.new("Folder")
	packages.Name = "Packages"
	packages.Parent = parent

	local packageNames = {
		"React",
		"ReactRoblox",
		"Fusion",
		"Vide",
		"Roact",
		"Iris",
	}
	for _, name in packageNames do
		local mod = Instance.new("ModuleScript")
		mod.Name = name
		mod.Source = "return {}"
		mod.Parent = packages
	end

	return packages
end

local function StarterOnboardingStoryHarness(props: HarnessProps)
	local createdSummary, setCreatedSummary = useState("No starter created yet")
	local createdCount, setCreatedCount = useState(0)

	local fixtures = useMemo(function()
		local rootFolder = Instance.new("Folder")
		rootFolder.Name = "StarterOnboardingStoryFixture"
		rootFolder.Parent = ReplicatedStorage

		local destinationFolder = Instance.new("Folder")
		destinationFolder.Name = "StarterDestination"
		destinationFolder.Parent = rootFolder

		local packagesRoot = Instance.new("Folder")
		packagesRoot.Name = "DetectedPackagesRoot"
		packagesRoot.Parent = rootFolder
		createPackageFixture(packagesRoot)

		local emptyRoot = Instance.new("Folder")
		emptyRoot.Name = "EmptyPackagesRoot"
		emptyRoot.Parent = rootFolder

		return {
			rootFolder = rootFolder,
			destinationFolder = destinationFolder,
			packagesRoot = packagesRoot,
			emptyRoot = emptyRoot,
		}
	end, {})

	useEffect(function()
		return function()
			fixtures.rootFolder:Destroy()
		end
	end, { fixtures })

	local plugin = useMemo(function()
		return MockPlugin.new()
	end, {})

	local store = useMemo(function()
		return createFlipbookStore({
			mode = AppMode.PluginWidget,
			plugin = plugin,
		})
	end, { plugin })

	local searchRoots = useMemo(function(): { Instance }
		return if props.hasDetectedPackages then { fixtures.packagesRoot } else { fixtures.emptyRoot }
	end, { props.hasDetectedPackages, fixtures } :: { unknown })

	local onStorybookCreated = useCallback(function(result: CreateStarterStorybookResult, framework: UiFrameworkType)
		setCreatedCount(function(prev)
			return prev + 1
		end)
		setCreatedSummary(`Created {result.folder.Name} ({framework}): {result.storyModule.Name}`)
	end, {})

	return e(ContextProviders, {
		plugin = plugin,
		store = store,
		colorMode = props.colorMode,
		themeName = props.themeName,
		overlayGui = props.overlayGui,
	}, {
		Root = e(View, {
			tag = "size-full col bg-surface-200",
		}, {
			StatusBar = e(View, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y row align-y-center flex-x-between padding-x-large padding-y-small bg-surface-0",
			}, {
				Summary = e(Text, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y shrink text-align-x-left text-body-small content-emphasis text-wrap",
					Text = createdSummary,
				}),

				Counter = e(Text, {
					LayoutOrder = 2,
					tag = "auto-xy text-caption-medium content-muted",
					Text = `Created count: {createdCount}`,
				}),
			}),

			StatusDivider = e(Divider, {
				LayoutOrder = 2,
			}),

			Content = e(View, {
				LayoutOrder = 3,
				tag = "size-full shrink",
			}, {
				Onboarding = e(StarterOnboardingView, {
					initialWorkflow = props.workflow,
					initialFramework = props.framework,
					defaultDestination = fixtures.destinationFolder :: Instance,
					packageSearchRoots = searchRoots,
					onStorybookCreated = onStorybookCreated,
				}),
			}),
		}),
	})
end

return {
	summary = "Smart empty state and starter storybook onboarding for Studio and Rojo workflows across Plain Luau, React, Fusion, Vide, Roact, and Iris.",
	react = React,
	reactRoblox = ReactRoblox,
	controls = {
		workflow = Storyteller.createSelectControl({
			WorkflowMode.Studio,
			WorkflowMode.Rojo,
		}, WorkflowMode.Studio),
		framework = Storyteller.createSelectControl({
			UiFramework.Plain,
			UiFramework.React,
			UiFramework.Fusion,
			UiFramework.Vide,
			UiFramework.Roact,
			UiFramework.Iris,
		}, UiFramework.Plain),
		hasDetectedPackages = true,
	},
	story = function(props: {
		controls: {
			workflow: WorkflowModeType,
			framework: UiFrameworkType,
			hasDetectedPackages: boolean,
		},
		colorMode: Foundation.ColorMode?,
		themeName: Foundation.ThemeName?,
		container: GuiBase2d?,
	})
		return e(StarterOnboardingStoryHarness, {
			workflow = props.controls.workflow,
			framework = props.controls.framework,
			hasDetectedPackages = props.controls.hasDetectedPackages,
			colorMode = props.colorMode,
			themeName = props.themeName,
			overlayGui = props.container,
		})
	end,
	journeys = {
		studioPlainStarter = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.expectText("Set up your first Storybook")
				j.expectText("Standard Roblox Instances with zero package dependencies. Works in any blank place.")

				j.clickText("Preview generated code")
				j.expectText("Starter.storybook.luau")
				j.clickText("StarterButton.story.luau")

				j.clickText("Create Starter Storybook")
				j.expectText("Created StarterStorybook (Plain): StarterButton.story")
				j.expectText("Created count: 1")
			end,
		}),

		studioReactAutoDetect = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.clickText("React")
				j.expectText("React Luau components rendered with ReactRoblox.")
				j.expectText("Detected your package modules automatically. You can override any selection below.")
				j.expectText("ReplicatedStorage.StarterOnboardingStoryFixture.DetectedPackagesRoot.Packages.React")
				j.expectText(
					"ReplicatedStorage.StarterOnboardingStoryFixture.DetectedPackagesRoot.Packages.ReactRoblox"
				)

				j.clickText("Create Starter Storybook")
				j.expectText("Created StarterStorybook (React): StarterButton.story")
				j.expectText("Created count: 1")
			end,
		}),

		studioFusionAndVide = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.clickText("Fusion")
				j.expectText("Reactive Fusion components driven by live Storyteller controls.")
				j.expectText("Ready")

				j.clickText("Vide")
				j.expectText("Fine-grained Vide components backed by reactive sources.")
				j.expectText("Ready")

				j.clickText("Create Starter Storybook")
				j.expectText("Created StarterStorybook (Vide): StarterButton.story")
			end,
		}),

		rojoFrameworkTour = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.clickText("Rojo / Filesystem")
				j.expectText(
					"Rojo syncs files from disk, so Flipbook leaves your DataModel untouched. Add these files to your repository and sync with Rojo to preview your first story."
				)
				j.expectText("src/StarterStorybook/Starter.storybook.luau")

				j.clickText("React")
				j.clickText("StarterButton.story.luau")
				j.expectText("src/StarterStorybook/StarterButton.story.luau")

				j.clickText("Fusion")
				j.expectText("Reactive Fusion components driven by live Storyteller controls.")

				j.clickText("Vide")
				j.expectText("Fine-grained Vide components backed by reactive sources.")

				j.clickText("Iris")
				j.expectText("src/StarterStorybook/StarterPanel.story.luau")
				j.expectText("Created count: 0")
			end,
		}),
	},
}
