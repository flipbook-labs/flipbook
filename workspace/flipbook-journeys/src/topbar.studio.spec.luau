local RunService = game:GetService("RunService")

local JestGlobals = require("@pkg/JestGlobals")
local ReactRoblox = require("@pkg/ReactRoblox")

local getTestWidget = require("@workspace/test-runner/src/studio/getTestWidget")
local mountJourney = require("./mountJourney")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local currentJourney: mountJourney.Journey?
local journey: mountJourney.Journey

beforeEach(function()
	currentJourney = nil
	local mounted = mountJourney()
	currentJourney = mounted
	journey = mounted
end)

afterEach(function()
	if currentJourney then
		local mounted = currentJourney
		currentJourney = nil
		mounted.destroy()
	end
end)

local function getJourneyRoot(): Frame
	local widget = getTestWidget()
	local root = widget:FindFirstChild("Journey")
	assert(root and root:IsA("Frame"), "expected mounted Journey container inside test widget")
	return root
end

local function animateWidth(target: Frame, fromWidth: number, toWidth: number, duration: number)
	local elapsed = 0
	while elapsed < duration do
		act(function()
			elapsed += RunService.Heartbeat:Wait()
			local t = math.clamp(elapsed / duration, 0, 1)
			local eased = t * t * (3 - 2 * t)
			local width = math.round(fromWidth + (toWidth - fromWidth) * eased)
			target.Size = UDim2.new(0, width, 1, 0)
		end)
	end
	act(function()
		target.Size = UDim2.new(0, toWidth, 1, 0)
		task.wait(0.25)
	end)
	journey.settle()
end

test(
	"hides Topbar badges via CompactTopbar StyleQuery on narrow widths and enables story action groups when a Story opens",
	function()
		local root = getJourneyRoot()
		local topbar = root:FindFirstChild("Topbar", true)
		assert(topbar and topbar:IsA("GuiObject"), "expected Topbar GuiObject")

		local compactQuery = topbar:FindFirstChild("CompactTopbar")
		assert(compactQuery and compactQuery:IsA("StyleQuery"), "expected CompactTopbar StyleQuery")

		local badgeCluster = topbar:FindFirstChild("BadgeCluster", true)
		assert(badgeCluster and badgeCluster:IsA("GuiObject"), "expected BadgeCluster GuiObject in dev build")

		local zoomGroup = topbar:FindFirstChild("Zoom", true)
		local viewsGroup = topbar:FindFirstChild("Views", true)
		assert(zoomGroup and zoomGroup:IsA("GuiObject"), "expected Zoom group")
		assert(viewsGroup and viewsGroup:IsA("GuiObject"), "expected Views group")

		-- Initial 800px widget leaves Topbar wider than 520px, so badges show and story groups start non-interactable.
		expect(compactQuery.IsActive).toBe(false)
		expect(badgeCluster:GetStyled("Visible")).toBe(true)
		expect(zoomGroup.Interactable).toBe(false)
		expect(viewsGroup.Interactable).toBe(false)

		local initialWidth = root.AbsoluteSize.X

		-- Narrow the host so Topbar drops below 520px; CompactTopbar activates and hides BadgeCluster natively.
		animateWidth(root, initialWidth, 640, 0.7)
		expect(compactQuery.IsActive).toBe(true)
		expect(badgeCluster:GetStyled("Visible")).toBe(false)

		act(function()
			task.wait(0.45)
		end)

		-- Widen back to full width; CompactTopbar deactivates and BadgeCluster returns.
		animateWidth(root, 640, initialWidth, 0.7)
		act(function()
			root.Size = UDim2.fromScale(1, 1)
			task.wait(0.2)
		end)
		expect(compactQuery.IsActive).toBe(false)
		expect(badgeCluster:GetStyled("Visible")).toBe(true)

		-- Opening a Story flips Interactable to true on the Zoom and Views action groups.
		journey.clickText("Example Storybook")
		journey.clickText("Functional")
		journey.waitForText("Functional Story", "TextLabel")

		expect(zoomGroup.Interactable).toBe(true)
		expect(viewsGroup.Interactable).toBe(true)
	end
)
