local JestGlobals = require("@pkg/JestGlobals")
local ReactRoblox = require("@pkg/ReactRoblox")
local Telemetry = require(script.Parent.Parent["flipbook-telemetry"])

local LocalStorageStore = require("@workspace/flipbook-core/src/Plugin/LocalStorageStore")
local MockPlugin = require("@workspace/flipbook-core/src/Testing/MockPlugin")
local clickAsync = require("@workspace/test-runner/src/studio/clickAsync")
local createFlipbookApp = require("@workspace/flipbook-core/src/createFlipbookApp")
local getTestWidget = require("@workspace/test-runner/src/studio/getTestWidget")
local scrollIntoView = require("@workspace/test-runner/src/studio/scrollIntoView")
local typeAsync = require("@workspace/test-runner/src/studio/typeAsync")

local act = ReactRoblox.act
local expect = JestGlobals.expect

-- How long a step waits for what it's looking for before failing.
local WAIT_TIMEOUT = 5

-- How long the app must go unchanged before the next step, and how long to
-- wait for that before failing.
local SETTLE_SECONDS = 0.5
local SETTLE_TIMEOUT = 15

export type Journey = {
	--- Waits until exactly one shown element displays `text`, and returns it.
	--- Pass `className` to only match that class, such as "TextButton".
	waitForText: (text: string, className: string?) -> GuiObject,
	--- Returns whether any shown element displays `text` right now.
	hasText: (text: string, className: string?) -> boolean,
	--- Waits for the element that displays `text`, scrolls it into view, then
	--- clicks it.
	clickText: (text: string, className: string?) -> (),
	--- Waits for the TextBox showing `placeholder`, then replaces its text.
	typeInto: (placeholder: string, text: string) -> (),
	--- Waits until no shown element displays `text`.
	waitForTextGone: (text: string, className: string?) -> (),
	--- Waits until exactly one shown element has this Foundation `testId`.
	waitForTestId: (testId: string) -> GuiObject,
	--- Waits until no shown element has this Foundation `testId`.
	waitForTestIdGone: (testId: string) -> (),
	--- Waits for the app's layout to stop changing, after something outside the app,
	--- such as a module being edited, gives it work to do.
	settle: () -> (),
	destroy: () -> (),
}

-- An element counts as shown when it and every GuiObject above it are visible.
local function isShown(instance: GuiObject): boolean
	local current: Instance? = instance
	while current and current:IsA("GuiObject") do
		if not current.Visible then
			return false
		end
		current = current.Parent
	end
	return true
end

local function findShown(root: Instance, predicate: (guiObject: GuiObject) -> boolean): { GuiObject }
	local matches = {}
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("GuiObject") and predicate(descendant) and isShown(descendant) then
			table.insert(matches, descendant)
		end
	end
	return matches
end

local function describeMatches(matches: { GuiObject }): string
	local paths = {}
	for _, match in matches do
		table.insert(paths, match:GetFullName())
	end
	return table.concat(paths, "\n")
end

-- A summary of every element's place and size, which changes whenever the
-- app adds, removes, moves, or resizes anything.
local function describeLayout(root: Instance): string
	local parts = {}
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("GuiObject") then
			table.insert(parts, `{descendant.AbsolutePosition}{descendant.AbsoluteSize}`)
		end
	end
	return table.concat(parts, ";")
end

-- Lists the text on screen, so a failed wait shows what the journey saw.
local function describeScreen(root: Instance): string
	local texts = {}
	for _, guiObject in
		findShown(root, function(guiObject)
			return (guiObject:IsA("TextLabel") or guiObject:IsA("TextButton") or guiObject:IsA("TextBox"))
				and (guiObject :: TextLabel).Text ~= ""
		end)
	do
		table.insert(texts, `{guiObject.ClassName} "{(guiObject :: TextLabel).Text}"`)
	end
	return table.concat(texts, "\n")
end

--[[
	Mounts the whole Flipbook app in the Studio specs' test widget, the way the
	plugin mounts it in its own widget, and returns the steps a journey takes
	through it. The app lists the dev plugin's own Storybooks, including the
	example Storybook in `workspace/example`.

	The widget's title shows the running test's name until `destroy` is called.

	The app's telemetry client starts out declined. So the consent dialog stays
	closed, and nothing a journey does is sent.

	Specs run with React's mock scheduler, which only renders inside `act`.
	Each step runs its input inside `act`, and the waits give React a frame
	inside `act` between checks, so updates that arrive later still render.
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

	--[[
		Waits until the app has gone SETTLE_SECONDS with nothing added, removed,
		moved, or resized. Storybooks keep arriving for a while after the app
		mounts, and each one reorders the sidebar. A row clicked while that's
		happening can move out from under the mouse. Steps change the app too,
		so mounting and every step end with this.
	]]
	local function settle(after: string)
		local settledFor = 0
		local elapsed = 0
		local lastLayout = describeLayout(container)
		while settledFor < SETTLE_SECONDS do
			if elapsed > SETTLE_TIMEOUT then
				error(`the app kept changing for {SETTLE_TIMEOUT} seconds after {after}`)
			end
			local frameTime = 0
			act(function()
				frameTime = task.wait()
			end)
			elapsed += frameTime
			local layout = describeLayout(container)
			settledFor = if layout == lastLayout then settledFor + frameTime else 0
			lastLayout = layout
		end
	end

	--[[
		The local storage store lives at module level, so every app mounted in
		one spec file shares it. Clearing it when a journey ends keeps the Story
		it opened, or anything it pinned, from being restored in the next one.
	]]
	local function destroy()
		local ok, problem = pcall(function()
			local localStorageStore = LocalStorageStore.get()
			localStorageStore.waitForLoaded()
			act(function()
				localStorageStore.setStorage({})
				app.destroy()
			end)
		end)
		container:Destroy()
		if widget:IsA("DockWidgetPluginGui") and widgetTitle then
			widget.Title = widgetTitle
		end
		if not ok then
			error(problem, 0)
		end
	end

	local mounted, problem = pcall(function()
		act(function()
			app.mount()
		end)
		settle("mounting")
	end)
	if not mounted then
		pcall(destroy)
		error(problem, 0)
	end

	-- Matches labels and buttons. A TextBox's text is what someone typed, not
	-- something the app displays, so typing a search term doesn't make the
	-- search box match it.
	local function matchText(text: string, className: string?): (guiObject: GuiObject) -> boolean
		return function(guiObject)
			if className and not guiObject:IsA(className) then
				return false
			end
			if guiObject:IsA("TextLabel") or guiObject:IsA("TextButton") then
				return guiObject.Text == text
			end
			return false
		end
	end

	local function waitFor(description: string, predicate: (guiObject: GuiObject) -> boolean): GuiObject
		local elapsed = 0
		while true do
			local matches = findShown(container, predicate)
			if #matches == 1 then
				return matches[1]
			elseif #matches > 1 then
				error(`{description} matched {#matches} elements:\n{describeMatches(matches)}`)
			end

			if elapsed > WAIT_TIMEOUT then
				error(
					`{description} didn't appear within {WAIT_TIMEOUT} seconds. On screen:\n{describeScreen(container)}`
				)
			end
			act(function()
				elapsed += task.wait()
			end)
		end
	end

	local function waitForText(text: string, className: string?): GuiObject
		return waitFor(`text "{text}"`, matchText(text, className))
	end

	local function hasText(text: string, className: string?): boolean
		return #findShown(container, matchText(text, className)) > 0
	end

	local function clickText(text: string, className: string?)
		local target = waitForText(text, className)
		act(function()
			scrollIntoView(target)
			clickAsync(widget, target)
		end)
		settle(`clicking "{text}"`)
	end

	local function typeInto(placeholder: string, text: string)
		local target = waitFor(`a TextBox with placeholder "{placeholder}"`, function(guiObject)
			return guiObject:IsA("TextBox") and guiObject.PlaceholderText == placeholder
		end) :: TextBox
		act(function()
			scrollIntoView(target)
			typeAsync(widget, target, text)
		end)
		settle(`typing "{text}"`)
	end

	local function waitForGone(description: string, predicate: (guiObject: GuiObject) -> boolean)
		local elapsed = 0
		while #findShown(container, predicate) > 0 do
			if elapsed > WAIT_TIMEOUT then
				error(`{description} was still shown after {WAIT_TIMEOUT} seconds`)
			end
			act(function()
				elapsed += task.wait()
			end)
		end
	end

	local function waitForTextGone(text: string, className: string?)
		waitForGone(`text "{text}"`, matchText(text, className))
	end

	-- Foundation tags a component given a `testId` with `data-testid=<testId>`.
	local function matchTestId(testId: string): (guiObject: GuiObject) -> boolean
		local tag = `data-testid={testId}`
		return function(guiObject)
			return guiObject:HasTag(tag)
		end
	end

	local function waitForTestId(testId: string): GuiObject
		return waitFor(`test ID "{testId}"`, matchTestId(testId))
	end

	local function waitForTestIdGone(testId: string)
		waitForGone(`test ID "{testId}"`, matchTestId(testId))
	end

	return {
		waitForText = waitForText,
		hasText = hasText,
		clickText = clickText,
		typeInto = typeInto,
		waitForTextGone = waitForTextGone,
		waitForTestId = waitForTestId,
		waitForTestIdGone = waitForTestIdGone,
		settle = function()
			settle("an outside change")
		end,
		destroy = destroy,
	}
end

return mountJourney
