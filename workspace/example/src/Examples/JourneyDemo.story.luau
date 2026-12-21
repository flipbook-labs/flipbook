local Flipbook = require("@workspace/flipbook-api/src")

local story: Flipbook.Story<unknown> = {
	summary = "Interactive counter and greeting card showcasing imperative Flipbook journeys with QueryDescendants selectors, relative timing, and journey-scoped actions.",
	controls = {
		step = Flipbook.number(1, {
			range = NumberRange.new(1, 10),
			step = 1,
		}),
		defaultGreeting = Flipbook.string("Guest"),
	},
	story = function(parent: GuiObject, props)
		local count = 0
		local stepValue = if typeof(props.controls.step) == "number" then props.controls.step else 1
		local name = if typeof(props.controls.defaultGreeting) == "string"
			then props.controls.defaultGreeting
			else "Guest"

		local root = Instance.new("Frame")
		root.Name = "JourneyDemoRoot"
		root.Size = UDim2.fromOffset(360, 220)
		root.BackgroundColor3 = Color3.fromRGB(36, 38, 44)
		root.BorderSizePixel = 0

		local rootCorner = Instance.new("UICorner")
		rootCorner.CornerRadius = UDim.new(0, 8)
		rootCorner.Parent = root

		local rootPadding = Instance.new("UIPadding")
		rootPadding.PaddingTop = UDim.new(0, 16)
		rootPadding.PaddingBottom = UDim.new(0, 16)
		rootPadding.PaddingLeft = UDim.new(0, 16)
		rootPadding.PaddingRight = UDim.new(0, 16)
		rootPadding.Parent = root

		local rootLayout = Instance.new("UIListLayout")
		rootLayout.SortOrder = Enum.SortOrder.LayoutOrder
		rootLayout.Padding = UDim.new(0, 12)
		rootLayout.Parent = root

		local greetingLabel = Instance.new("TextLabel")
		greetingLabel.Name = "GreetingLabel"
		greetingLabel.LayoutOrder = 1
		greetingLabel.Size = UDim2.new(1, 0, 0, 28)
		greetingLabel.BackgroundTransparency = 1
		greetingLabel.Font = Enum.Font.GothamBold
		greetingLabel.TextSize = 18
		greetingLabel.TextXAlignment = Enum.TextXAlignment.Left
		greetingLabel.TextColor3 = Color3.fromRGB(240, 242, 248)
		greetingLabel.Text = `Hello, {name}!`
		greetingLabel.Parent = root

		local countLabel = Instance.new("TextLabel")
		countLabel.Name = "CountLabel"
		countLabel.LayoutOrder = 2
		countLabel.Size = UDim2.new(1, 0, 0, 24)
		countLabel.BackgroundTransparency = 1
		countLabel.Font = Enum.Font.GothamMedium
		countLabel.TextSize = 16
		countLabel.TextXAlignment = Enum.TextXAlignment.Left
		countLabel.TextColor3 = Color3.fromRGB(185, 195, 215)
		countLabel.Text = `Count: {count}`
		countLabel.Parent = root

		local nameInput = Instance.new("TextBox")
		nameInput.Name = "NameInput"
		nameInput.LayoutOrder = 3
		nameInput.Size = UDim2.new(1, 0, 0, 32)
		nameInput.BackgroundColor3 = Color3.fromRGB(24, 26, 30)
		nameInput.BorderSizePixel = 0
		nameInput.ClearTextOnFocus = false
		nameInput.Font = Enum.Font.Gotham
		nameInput.TextSize = 14
		nameInput.TextXAlignment = Enum.TextXAlignment.Left
		nameInput.TextColor3 = Color3.fromRGB(240, 242, 248)
		nameInput.PlaceholderColor3 = Color3.fromRGB(130, 138, 154)
		nameInput.PlaceholderText = "Enter a name..."
		nameInput.Text = name
		nameInput.Parent = root

		local inputCorner = Instance.new("UICorner")
		inputCorner.CornerRadius = UDim.new(0, 6)
		inputCorner.Parent = nameInput

		local inputPadding = Instance.new("UIPadding")
		inputPadding.PaddingLeft = UDim.new(0, 10)
		inputPadding.PaddingRight = UDim.new(0, 10)
		inputPadding.Parent = nameInput

		nameInput:GetPropertyChangedSignal("Text"):Connect(function()
			name = nameInput.Text
			greetingLabel.Text = `Hello, {name}!`
		end)

		local buttonRow = Instance.new("Frame")
		buttonRow.Name = "ButtonRow"
		buttonRow.LayoutOrder = 4
		buttonRow.Size = UDim2.new(1, 0, 0, 36)
		buttonRow.BackgroundTransparency = 1
		buttonRow.Parent = root

		local buttonLayout = Instance.new("UIListLayout")
		buttonLayout.FillDirection = Enum.FillDirection.Horizontal
		buttonLayout.SortOrder = Enum.SortOrder.LayoutOrder
		buttonLayout.Padding = UDim.new(0, 8)
		buttonLayout.Parent = buttonRow

		local incrementButton = Instance.new("TextButton")
		incrementButton.Name = "IncrementButton"
		incrementButton.LayoutOrder = 1
		incrementButton.Size = UDim2.fromOffset(120, 36)
		incrementButton.BackgroundColor3 = Color3.fromRGB(58, 130, 246)
		incrementButton.BorderSizePixel = 0
		incrementButton.Font = Enum.Font.GothamBold
		incrementButton.TextSize = 14
		incrementButton.TextColor3 = Color3.fromRGB(255, 255, 255)
		incrementButton.Text = "Increment"
		incrementButton.Parent = buttonRow

		local incCorner = Instance.new("UICorner")
		incCorner.CornerRadius = UDim.new(0, 6)
		incCorner.Parent = incrementButton

		incrementButton.Activated:Connect(function()
			count += stepValue
			countLabel.Text = `Count: {count}`
		end)

		local resetButton = Instance.new("TextButton")
		resetButton.Name = "ResetButton"
		resetButton.LayoutOrder = 2
		resetButton.Size = UDim2.fromOffset(96, 36)
		resetButton.BackgroundColor3 = Color3.fromRGB(70, 74, 86)
		resetButton.BorderSizePixel = 0
		resetButton.Font = Enum.Font.GothamMedium
		resetButton.TextSize = 14
		resetButton.TextColor3 = Color3.fromRGB(240, 242, 248)
		resetButton.Text = "Reset"
		resetButton.Parent = buttonRow

		local resetCorner = Instance.new("UICorner")
		resetCorner.CornerRadius = UDim.new(0, 6)
		resetCorner.Parent = resetButton

		resetButton.Activated:Connect(function()
			count = 0
			countLabel.Text = `Count: {count}`
		end)

		root.Parent = parent

		return function()
			root:Destroy()
		end
	end,
	journeys = {
		incrementAndGreet = Flipbook.journey({
			startTime = 0.4,
			actions = {
				recordMilestone = function(label: string)
					return `Recorded: {label}`
				end,
			},
			play = function(j)
				j.clickText("Increment")
				j.expectText("Count: 1")

				j.wait(0.6)
				j.click('TextButton[Text = "Increment"]')
				j.expectVisible('TextLabel[Text = "Count: 2"]')

				j.typeInto("Enter a name...", "Flipbook")
				j.expectText("Hello, Flipbook!")

				j.action("recordMilestone", "Reached 2")

				j.wait(0.4)
				j.click("#ResetButton")
				j.step("Confirm reset count", function()
					j.expectText("Count: 0")
				end)
			end,
		}),

		quickIncrement = Flipbook.journey(function(j)
			j.clickText("Increment")
			j.expectText("Count: 1")
		end),
	},
}

return story
