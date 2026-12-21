local JestGlobals = require("@pkg/JestGlobals")

local findMatchingElements = require("@root/Engine/findMatchingElements")

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local test = JestGlobals.test

describe("findMatchingElements", function()
	test("matches visible text and ignores hidden ancestors", function()
		local root = Instance.new("Frame")

		local visibleLabel = Instance.new("TextLabel")
		visibleLabel.Text = "Submit"
		visibleLabel.Parent = root

		local hiddenGroup = Instance.new("Frame")
		hiddenGroup.Visible = false
		hiddenGroup.Parent = root

		local hiddenLabel = Instance.new("TextLabel")
		hiddenLabel.Text = "Submit"
		hiddenLabel.Parent = hiddenGroup

		local matches = findMatchingElements(root, {
			text = "Submit",
		})
		expect(#matches).toBe(1)
		expect(matches[1]).toBe(visibleLabel)

		root:Destroy()
	end)

	test("matches TextBox by placeholder text", function()
		local root = Instance.new("Frame")

		local box = Instance.new("TextBox")
		box.PlaceholderText = "Search..."
		box.Text = "typed value"
		box.Parent = root

		local matches = findMatchingElements(root, {
			placeholder = "Search...",
		})
		expect(#matches).toBe(1)
		expect(matches[1]).toBe(box)

		root:Destroy()
	end)

	test("matches visible image assets and falls back to testId escape hatch", function()
		local root = Instance.new("Frame")

		local icon = Instance.new("ImageButton")
		icon.Image = "rbxassetid://12345"
		icon:AddTag("data-testid=save-icon")
		icon.Parent = root

		local byImage = findMatchingElements(root, {
			image = "rbxassetid://12345",
		})
		expect(#byImage).toBe(1)
		expect(byImage[1]).toBe(icon)

		local byTestId = findMatchingElements(root, {
			testId = "save-icon",
		})
		expect(#byTestId).toBe(1)
		expect(byTestId[1]).toBe(icon)

		root:Destroy()
	end)
end)
