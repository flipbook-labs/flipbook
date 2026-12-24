local RunService = game:GetService("RunService")

local Foundation = require("@rbxpkg/Foundation")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local StoryError = require("./StoryError")
local clickAsync = require("@workspace/test-runner/src/studio/clickAsync")
local getTestWidget = require("@workspace/test-runner/src/studio/getTestWidget")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

-- How long the layout has to hold still before a click, and how long to wait
-- for that before failing.
local SETTLE_SECONDS = 0.5
local SETTLE_TIMEOUT = 5

local widget: DockWidgetPluginGui
local container: Frame
local root: ReactRoblox.RootType

beforeEach(function()
	widget = getTestWidget()

	container = Instance.new("Frame")
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundTransparency = 1
	container.Parent = widget

	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	root:unmount()
	RunService.Heartbeat:Wait()
	container:Destroy()
end)

local function describeLayout(view: Instance): string
	local parts = {}
	for _, descendant in view:GetDescendants() do
		if descendant:IsA("GuiObject") then
			table.insert(parts, `{descendant.AbsolutePosition}{descendant.AbsoluteSize}`)
		end
	end
	return table.concat(parts, ";")
end

-- StoryError keeps resizing for several frames after it mounts as
-- AutomaticSize settles, so clicking before layout stops moving can hit an
-- adjacent row.
local function waitForLayoutToSettle()
	local settledFor = 0
	local elapsed = 0
	local lastLayout = describeLayout(container)
	while settledFor < SETTLE_SECONDS do
		if elapsed > SETTLE_TIMEOUT then
			error(`the error view kept changing for {SETTLE_TIMEOUT} seconds`)
		end
		local frameTime = RunService.Heartbeat:Wait()
		elapsed += frameTime
		local layout = describeLayout(container)
		settledFor = if layout == lastLayout then settledFor + frameTime else 0
		lastLayout = layout
	end
end

test("clicking a line of the story's source opens the script at that line", function()
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "OutOfRange.story"
	storyModule.Source = table.concat({
		"return {",
		"\tcontrols = {",
		"\t\tcount = {",
		'\t\t\ttype = "Number",',
		"\t\t\tdefault = -10,",
		"\t\t},",
		"\t},",
		"}",
	}, "\n")

	local onOpenScript, onOpenScriptFn = jest.fn()
	root:render(React.createElement(Foundation.FoundationProvider, nil, {
		StoryError = React.createElement(StoryError, {
			storyModule = storyModule,
			errorMessage = 'Invalid controls schema: control "count" (Number): default value "-10" must be a number within the range [0, 100]',
			onOpenScript = onOpenScriptFn,
		}),
	}))

	RunService.Heartbeat:Wait()
	RunService.Heartbeat:Wait()
	waitForLayoutToSettle()

	local row = container:FindFirstChild("Line_3", true)
	assert(row and row:IsA("GuiObject"), "no row for line 3")
	clickAsync(widget, row)
	RunService.Heartbeat:Wait()

	expect(onOpenScript).toHaveBeenCalledTimes(1)
	expect(onOpenScript).toHaveBeenCalledWith(3)
end)
