local RunService = game:GetService("RunService")

local Foundation = require("@rbxpkg/Foundation")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local RobloxProfile = require("./RobloxProfile")
local getTestWidget = require("@workspace/test-runner/src/studio/getTestWidget")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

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

local function waitFrames(count: number)
	for _ = 1, count do
		RunService.Heartbeat:Wait()
	end
end

local function findUsernameLabel(): TextLabel
	local label = container:FindFirstChild("Username", true)
	assert(label and label:IsA("TextLabel"), "expected Username TextLabel to render")
	return label
end

test("fades in the resolved username with TweenService", function()
	local releaseLookup = false

	root:render(React.createElement(ContextProviders, {
		plugin = MockPlugin.new(),
	}, {
		Stage = React.createElement(Foundation.View, {
			tag = "size-full bg-surface-100 row align-x-center align-y-center",
		}, {
			Profile = React.createElement(RobloxProfile, {
				userId = 1,
				getUsernameAsync = function()
					while not releaseLookup do
						task.wait(0.05)
					end
					return "Roblox"
				end,
			}),
		}),
	}))
	waitFrames(3)

	local label = findUsernameLabel()
	expect(label.Text).toBe("")
	expect(label.TextTransparency).toBe(1)

	-- Keep the pre-resolved state visible briefly before triggering the fade-in.
	task.wait(0.35)

	releaseLookup = true

	local observedMidTween = false
	local elapsed = 0
	while elapsed < 1 do
		elapsed += RunService.Heartbeat:Wait()
		if label.Text == "@Roblox" and label.TextTransparency > 0.01 and label.TextTransparency < 0.99 then
			observedMidTween = true
		end
		if label.Text == "@Roblox" and label.TextTransparency <= 0.01 and elapsed >= 0.4 then
			break
		end
	end

	expect(label.Text).toBe("@Roblox")
	expect(observedMidTween).toBe(true)
	expect(label.TextTransparency).toBeCloseTo(0, 2)

	task.wait(0.4)
end)
