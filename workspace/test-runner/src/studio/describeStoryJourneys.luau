local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local JestGlobals = require("@pkg/JestGlobals")

local getTestWidget = require("@root/studio/getTestWidget")

local describe = JestGlobals.describe
local test = JestGlobals.test

local PlaybackMode = FlipbookJourneys.PlaybackMode

--[[
	Registers one Jest Studio test for each journey declared on `story.journeys`.
	Each test mounts the Story into the Studio test widget, runs its journey in
	fast-forward mode, and fails with the failing step's diagnostics if it does
	not complete.
]]
local function describeStoryJourneys(suiteName: string, story: unknown)
	assert(typeof(story) == "table", `Story "{suiteName}" must be a table`)
	local storyTable = story :: { [string]: unknown }
	assert(typeof(storyTable.journeys) == "table", `Story "{suiteName}" has no journeys table`)

	local names: { string } = {}
	for name in storyTable.journeys :: { [string]: unknown } do
		table.insert(names, name)
	end
	table.sort(names)

	describe(suiteName, function()
		for _, journeyName in names do
			test(journeyName, function()
				local widget = getTestWidget()
				local displayTitle = `{suiteName} › {journeyName}`
				local widgetTitle = if widget:IsA("DockWidgetPluginGui") then widget.Title else nil
				if widget:IsA("DockWidgetPluginGui") and widgetTitle then
					widget.Title = `{widgetTitle}: {displayTitle}`
				end
				widget:SetAttribute("Title", displayTitle)

				local ok, resultOrErr = pcall(function()
					return FlipbookJourneys.runStoryJourney(story, journeyName, {
						widget = widget,
						fastForward = _G.__FLIPBOOK_PREVIEW_MODE__ ~= true,
					})
				end)

				widget:SetAttribute("Title", nil)
				if widget:IsA("DockWidgetPluginGui") and widgetTitle then
					widget.Title = widgetTitle
				end

				if not ok then
					error(resultOrErr, 0)
				end

				local result = resultOrErr :: FlipbookJourneys.JourneyRunResult
				if result.status ~= PlaybackMode.Completed then
					error(result.problem or `Journey "{journeyName}" finished with status {result.status}`, 0)
				end
			end)
		end
	end)
end

return describeStoryJourneys
