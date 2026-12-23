local RunService = game:GetService("RunService")

local Storyteller = require("@pkg/Storyteller")

local runJourney = require("@root/runner/runJourney")
local types = require("@root/runner/types")
local virtualCursor = require("@root/input/virtualCursor")

type Journey = types.Journey
type JourneyRunResult = types.JourneyRunResult
type RunStoryJourneyOptions = types.RunStoryJourneyOptions

local function buildLoadedStory(
	rawStory: { [string]: unknown },
	name: string
): (Storyteller.LoadedStory<unknown>, (() -> ())?)
	if rawStory.source ~= nil and rawStory.storybook ~= nil then
		return (rawStory :: unknown) :: Storyteller.LoadedStory<unknown>, nil
	end

	local sourceModule = Instance.new("ModuleScript")
	sourceModule.Name = `{name}.story`

	local storybookModule = Instance.new("ModuleScript")
	storybookModule.Name = `{name}.storybook`

	local storybookPackages: { [string]: unknown } = {}
	if rawStory.packages == nil and rawStory.fusion ~= nil then
		storybookPackages.Fusion = rawStory.fusion
	end

	local storybook: Storyteller.LoadedStorybook = {
		name = name,
		storyRoots = {},
		source = storybookModule,
		packages = storybookPackages,
	}

	-- Run through Storyteller's own loader with a stub ModuleLoader so
	-- normalization, legacy package migration, and control schema migrations
	-- (such as legacy select arrays and UI Labs controls) match Flipbook.
	local stubLoader = {
		require = function(moduleScript: ModuleScript): unknown
			if moduleScript == sourceModule then
				return rawStory
			elseif moduleScript == storybookModule then
				return storybook
			end
			error(`Unexpected module require "{moduleScript:GetFullName()}" while loading journey story`, 0)
		end,
		getLastError = function()
			return nil
		end,
	}

	local loadedStory = Storyteller.loadStoryModule(sourceModule, storybook, (stubLoader :: unknown) :: never)

	local function cleanupModules()
		sourceModule:Destroy()
		storybookModule:Destroy()
	end

	return loadedStory, cleanupModules
end

--[[
	Mounts a Story into a clean container inside `options.widget` using
	Storyteller, runs the named journey from `story.journeys`, and unmounts
	everything afterward. Intended for unattended Jest Studio runs as well as
	programmatic journey execution outside Flipbook's UI.
]]
local function runStoryJourney(story: unknown, journeyName: string, options: RunStoryJourneyOptions): JourneyRunResult
	if typeof(story) ~= "table" then
		error(`Expected Story table, got {typeof(story)}`, 0)
	end
	local storyTable = story :: { [string]: unknown }
	if typeof(storyTable.journeys) ~= "table" then
		error(`Story has no journeys table`, 0)
	end

	local journey = (storyTable.journeys :: { [string]: Journey })[journeyName]
	if journey == nil then
		error(`Unknown journey "{journeyName}"`, 0)
	end

	local loadedStory, cleanupModules = buildLoadedStory(storyTable, journeyName)
	local container = Instance.new("Frame")
	container.Name = `StoryJourney_{journeyName}`
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundTransparency = 1
	container.Parent = options.widget

	local extraProps: { [string]: unknown } = {
		theme = "Dark",
		locale = "en-us",
		widget = options.widget,
	}
	if options.extraProps then
		for key, value in options.extraProps do
			extraProps[key] = value
		end
	end

	local controlOverrides: { [string]: unknown } = {}
	local unmountStory: (() -> ())? = nil

	local ok, resultOrErr = pcall(function(): JourneyRunResult
		local lifecycle = Storyteller.render(container, loadedStory, extraProps)
		unmountStory = lifecycle.unmount

		local function setControl(name: string, value: unknown)
			if loadedStory.controls == nil or loadedStory.controls[name] == nil then
				error(`Unknown Story control "{name}"`, 0)
			end
			controlOverrides[name] = value
			lifecycle.update(controlOverrides :: Storyteller.StoryControls, extraProps)
		end

		-- Wait two Heartbeats so React / UI frameworks commit and Studio lays
		-- out initial bounds before the first journey step runs.
		RunService.Heartbeat:Wait()
		RunService.Heartbeat:Wait()

		return runJourney(journey, {
			widget = options.widget,
			getRoots = function(): { Instance }
				local roots: { Instance } = { container }
				for _, child in options.widget:GetChildren() do
					if
						child ~= container
						and child.Name ~= virtualCursor.OVERLAY_NAME
						and not container:IsDescendantOf(child)
					then
						table.insert(roots, child)
					end
				end
				return roots
			end,
			controller = options.controller,
			fastForward = if options.fastForward ~= nil then options.fastForward else true,
			settleAfterInput = options.settleAfterInput,
			waitTimeout = options.waitTimeout,
			settleSeconds = options.settleSeconds,
			settleTimeout = options.settleTimeout,
			setControl = setControl,
			onStepsChanged = options.onStepsChanged,
		})
	end)

	local unmountOk = true
	local unmountErr: unknown = nil
	if unmountStory then
		unmountOk, unmountErr = pcall(unmountStory)
	end
	container:Destroy()
	if cleanupModules then
		cleanupModules()
	end

	if not ok then
		error(resultOrErr, 0)
	end

	if not unmountOk then
		error(unmountErr, 0)
	end

	return resultOrErr
end

return runStoryJourney
