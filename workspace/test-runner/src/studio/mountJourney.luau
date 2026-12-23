local RunService = game:GetService("RunService")

local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local JestGlobals = require("@pkg/JestGlobals")
local Telemetry = require("@workspace/flipbook-telemetry/src")

local LocalStorageStore = require("@workspace/flipbook-core/src/Plugin/LocalStorageStore")
local MockPlugin = require("@workspace/flipbook-core/src/Testing/MockPlugin")
local createFlipbookApp = require("@workspace/flipbook-core/src/createFlipbookApp")
local getTestWidget = require("@root/studio/getTestWidget")

local expect = JestGlobals.expect

export type Journey = {
	waitForText: (text: string, className: string?) -> GuiObject,
	hasText: (text: string, className: string?) -> boolean,
	clickText: (text: string, className: string?) -> (),
	typeInto: (placeholder: string, text: string) -> (),
	waitForTextGone: (text: string, className: string?) -> (),
	waitForTestId: (testId: string) -> GuiObject,
	waitForTestIdGone: (testId: string) -> (),
	query: (selector: string) -> { GuiObject },
	waitFor: (selector: string) -> GuiObject,
	waitForGone: (selector: string) -> (),
	click: (target: string | GuiObject) -> (),
	drag: (target: string | GuiObject, delta: Vector2, duration: number?) -> (),
	type: (target: string | GuiObject, text: string) -> (),
	settle: () -> (),
	destroy: () -> (),
}

--[[
	Mounts the whole Flipbook app in the Studio journeys' test widget, the way
	the plugin mounts it in its own widget, and returns a journey context driven
	by `flipbook-journeys`.
]]
local function mountJourney(): Journey
	local widget = getTestWidget()
	local widgetTitle = if widget:IsA("DockWidgetPluginGui") then widget.Title else nil
	if widget:IsA("DockWidgetPluginGui") and widgetTitle then
		widget.Title = `{widgetTitle}: {expect.getState().currentTestName}`
	end

	local container = Instance.new("Frame")
	container.Name = "Journey"
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundTransparency = 1
	container.Parent = widget

	local telemetry = Telemetry.create({
		context = {
			buildChannel = "test",
			buildHash = "test",
			buildVersion = "test",
		},
		readLegacyConsent = function()
			return Telemetry.ConsentState.Denied
		end,
		transport = function() end,
	})

	local app = createFlipbookApp(container, {
		plugin = MockPlugin.new(),
		telemetry = telemetry,
		trackLifecycleTelemetry = false,
	})

	local created = FlipbookJourneys.createJourneyContext({
		widget = widget,
		getRoots = function(): { Instance }
			return {
				container,
			}
		end,
		fastForward = false,
		settleAfterInput = true,
	})
	local ctx = created.context

	local function destroy()
		local ok, problem = pcall(function()
			local localStorageStore = LocalStorageStore.get()
			localStorageStore.waitForLoaded()
			localStorageStore.setStorage({})
			app.destroy()
		end)
		container:Destroy()
		FlipbookJourneys.virtualCursor.reset(widget)
		if widget:IsA("DockWidgetPluginGui") and widgetTitle then
			widget.Title = widgetTitle
		end
		if not ok then
			error(problem, 0)
		end
	end

	local mounted, problem = pcall(function()
		app.mount()
		ctx.settle()
	end)
	if not mounted then
		pcall(destroy)
		error(problem, 0)
	end

	-- Foundation tags a component given a `testId` with `data-testid=<testId>`.
	-- Note: `=` isn't valid inside a QueryDescendants `.tag` identifier, so
	-- test-id lookups check `HasTag` over GuiObjects gathered by QueryDescendants.
	local function findByTestId(testId: string): { GuiObject }
		local tag = `data-testid={testId}`
		local matches: { GuiObject } = {}
		for _, guiObject in ctx.query("GuiObject") do
			if guiObject:HasTag(tag) then
				table.insert(matches, guiObject)
			end
		end
		return matches
	end

	local function waitForTestId(testId: string): GuiObject
		local elapsed = 0
		while true do
			local matches = findByTestId(testId)
			if #matches == 1 then
				return matches[1]
			elseif #matches > 1 then
				error(`test ID "{testId}" matched {#matches} elements:\n{FlipbookJourneys.describeMatches(matches)}`)
			end
			if elapsed > 5 then
				error(`test ID "{testId}" didn't appear within 5 seconds. On screen:\n{FlipbookJourneys.describeScreen({
					container,
				})}`)
			end
			elapsed += RunService.Heartbeat:Wait()
		end
	end

	local function waitForTestIdGone(testId: string)
		local elapsed = 0
		while #findByTestId(testId) > 0 do
			if elapsed > 5 then
				error(`test ID "{testId}" was still shown after 5 seconds`)
			end
			elapsed += RunService.Heartbeat:Wait()
		end
	end

	return {
		waitForText = ctx.waitForText,
		hasText = ctx.hasText,
		clickText = ctx.clickText,
		typeInto = ctx.typeInto,
		waitForTextGone = ctx.waitForTextGone,
		waitForTestId = waitForTestId,
		waitForTestIdGone = waitForTestIdGone,
		query = ctx.query,
		waitFor = ctx.waitFor,
		waitForGone = ctx.waitForGone,
		click = ctx.click,
		drag = ctx.drag,
		type = ctx.type,
		settle = ctx.settle,
		destroy = destroy,
	}
end

return mountJourney
