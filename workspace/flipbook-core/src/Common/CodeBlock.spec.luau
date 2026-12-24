local CoreGui = game:GetService("CoreGui")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local createFoundationStub = require("@root/Testing/createFoundationStub")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

-- createFoundationStub's `ActionAlert.Foreground` and `Content.Muted` colors.
local ALERT_COLOR = Color3.new(1, 0, 0)
local MUTED_COLOR = Color3.new(0.7, 0.7, 0.7)

local SOURCE = table.concat({
	"return {",
	"\tvalue = 1,",
	"\tother = 2,",
	"}",
}, "\n")

-- Required in beforeEach, after Foundation is mocked.
local CodeBlock: typeof(require("./CodeBlock"))

local foundation = createFoundationStub()
local container: Folder
local root: ReactRoblox.RootType

beforeEach(function()
	jest.mock(script.Parent.Parent.Parent.Parent.RobloxPackages.Foundation, function()
		return foundation.components
	end)

	CodeBlock = require("./CodeBlock")

	container = Instance.new("Folder")
	container.Parent = CoreGui
	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
	container:Destroy()
end)

local function renderCodeBlock(highlightedLines: { [number]: boolean }?, onLineActivated: ((lineNumber: number) -> ())?)
	act(function()
		root:render(React.createElement(CodeBlock, {
			source = SOURCE,
			highlightedLines = highlightedLines,
			onLineActivated = onLineActivated,
		}))
	end)
end

local function getRow(lineNumber: number): GuiObject
	local row = container:FindFirstChild(`Line_{lineNumber}`, true)
	assert(row and row:IsA("GuiObject"), `no row for line {lineNumber}`)
	return row
end

local function getRowPart(lineNumber: number, partName: string): GuiObject
	local part = getRow(lineNumber):FindFirstChild(partName)
	assert(part and part:IsA("GuiObject"), `row {lineNumber} has no {partName}`)
	return part
end

test("marks only the highlighted lines with a tinted row, an accent bar, and an alert-colored line number", function()
	renderCodeBlock({
		[2] = true,
		[3] = true,
	})

	for _, lineNumber in { 2, 3 } do
		expect(getRow(lineNumber).BackgroundTransparency).toBeCloseTo(0.86)
		expect(getRowPart(lineNumber, "Accent").BackgroundTransparency).toBe(0)
		expect((getRowPart(lineNumber, "LineNumber") :: TextLabel).TextColor3).toEqual(ALERT_COLOR)
	end

	for _, lineNumber in { 1, 4 } do
		expect(getRow(lineNumber).BackgroundTransparency).toBe(1)
		expect(getRowPart(lineNumber, "Accent").BackgroundTransparency).toBe(1)
		expect((getRowPart(lineNumber, "LineNumber") :: TextLabel).TextColor3).toEqual(MUTED_COLOR)
	end
end)

test("makes each line a button only when lines can be activated", function()
	renderCodeBlock({ [2] = true })
	expect(getRow(1).ClassName).toBe("Frame")

	renderCodeBlock({ [2] = true }, function() end)
	expect(getRow(1).ClassName).toBe("TextButton")
	expect(getRow(4).ClassName).toBe("TextButton")
end)
