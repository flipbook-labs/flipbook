local RunService = game:GetService("RunService")

local Storyteller = require("@pkg/Storyteller")

local runJourney = require("@root/runner/runJourney")
local types = require("@root/runner/types")

type Journey = types.Journey
type JourneyRunResult = types.JourneyRunResult
type RunStoryJourneyOptions = types.RunStoryJourneyOptions

local function buildLoadedStory(rawStory: { [string]: unknown }, name: string): Storyteller.LoadedStory<unknown>
	if rawStory.source ~= nil and rawStory.storybook ~= nil then
		return (rawStory :: unknown) :: Storyteller.LoadedStory<unknown>
	end

	local packages: { [string]: unknown } = {}
	if typeof(rawStory.packages) == "table" then
		for key, value in rawStory.packages :: { [string]: unknown } do
			packages[key] = value
		end
	else
		if rawStory.react ~= nil then
			packages.React = rawStory.react
		end
		if rawStory.reactRoblox ~= nil then
			packages.ReactRoblox = rawStory.reactRoblox
		end
		if rawStory.roact ~= nil then
			packages.Roact = rawStory.roact
		end
		if rawStory.fusion ~= nil then
			packages.Fusion = rawStory.fusion
		end
	end

	local sourceModule = Instance.new("ModuleScript")
	sourceModule.Name = `{name}.story`

	local storybook: Storyteller.LoadedStorybook = {
		name = name,
		storyRoots = {},
		source = sourceModule,
		packages = packages,
	}

	return {
		id = name,
		name = if typeof(rawStory.name) == "string" then rawStory.name else name,
		story = rawStory.story,
		source = sourceModule,
		storybook = storybook,
		packages = packages,
		summary = if typeof(rawStory.summary) == "string" then rawStory.summary else nil,
		controls = if typeof(rawStory.controls) == "table"
			then (rawStory.controls :: unknown) :: Storyteller.StoryControlsSchema
			else nil,
		props = if typeof(rawStory.props) == "table" then (rawStory.props :: unknown) :: { [string]: unknown } else nil,
	}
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

	local loadedStory = buildLoadedStory(storyTable, journeyName)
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
					if child ~= container and not container:IsDescendantOf(child) then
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

	if unmountStory then
		pcall(unmountStory)
	end
	container:Destroy()

	if not ok then
		error(resultOrErr, 0)
	end

	return resultOrErr
end

return runStoryJourney
