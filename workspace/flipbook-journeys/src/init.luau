local PlaybackMode = require("@root/runner/PlaybackMode")
local StepStatus = require("@root/runner/StepStatus")
local clickAsync = require("@root/input/clickAsync")
local collectSearchRoots = require("@root/selectors/collectSearchRoots")
local createJourneyContext = require("@root/runner/createJourneyContext")
local createJourneyPlayer = require("@root/runner/createJourneyPlayer")
local createRunController = require("@root/runner/createRunController")
local dragAsync = require("@root/input/dragAsync")
local inputFeed = require("@root/input/inputFeed")
local inputTiming = require("@root/input/inputTiming")
local normalizeJourney = require("@root/runner/normalizeJourney")
local pressKeyAsync = require("@root/input/pressKeyAsync")
local queryShown = require("@root/selectors/queryShown")
local runJourney = require("@root/runner/runJourney")
local runStoryJourney = require("@root/runner/runStoryJourney")
local scrollIntoView = require("@root/input/scrollIntoView")
local typeAsync = require("@root/input/typeAsync")
local types = require("@root/runner/types")
local virtualCursor = require("@root/input/virtualCursor")

export type Journey = types.Journey
export type JourneyAction = types.JourneyAction
export type JourneyConfig = types.JourneyConfig
export type JourneyContext = types.JourneyContext
export type JourneyContextOptions = types.JourneyContextOptions
export type JourneyPlayFn = types.JourneyPlayFn
export type JourneyPlayer = types.JourneyPlayer
export type JourneyPlayerOptions = types.JourneyPlayerOptions
export type JourneyPlayerPlayOptions = types.JourneyPlayerPlayOptions
export type JourneyPlayerState = types.JourneyPlayerState
export type JourneyRunController = types.JourneyRunController
export type JourneyRunOptions = types.JourneyRunOptions
export type JourneyRunResult = types.JourneyRunResult
export type NormalizedJourney = types.NormalizedJourney
export type PlaybackMode = types.PlaybackMode
export type RunControllerOptions = types.RunControllerOptions
export type RunStoryJourneyOptions = types.RunStoryJourneyOptions
export type StepRecord = types.StepRecord
export type StepStatus = types.StepStatus
export type StoryJourneys = types.StoryJourneys

local function journey(definition: types.Journey): types.Journey
	return definition
end

return {
	PlaybackMode = PlaybackMode,
	StepStatus = StepStatus,

	clickAsync = clickAsync,
	collectSearchRoots = collectSearchRoots,
	createJourneyContext = createJourneyContext,
	createJourneyPlayer = createJourneyPlayer,
	createRunController = createRunController,
	describeMatches = queryShown.describeMatches,
	describeScreen = queryShown.describeScreen,
	dragAsync = dragAsync,
	inputFeed = inputFeed,
	inputTiming = inputTiming,
	isShown = queryShown.isShown,
	journey = journey,
	normalizeJourney = normalizeJourney,
	pressKeyAsync = pressKeyAsync,
	queryShown = queryShown.queryShown,
	queryShownByPlaceholder = queryShown.queryShownByPlaceholder,
	queryShownByText = queryShown.queryShownByText,
	runJourney = runJourney,
	runStoryJourney = runStoryJourney,
	scrollIntoView = scrollIntoView,
	typeAsync = typeAsync,
	virtualCursor = virtualCursor,
}
