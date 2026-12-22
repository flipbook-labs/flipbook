local Flipbook = require("@workspace/flipbook-api/src")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local e = React.createElement

type DemoProps = {
	step: number,
	defaultGreeting: string,
}

local function JourneyDemo(props: DemoProps)
	local count, setCount = React.useState(0)
	local name, setName = React.useState(props.defaultGreeting)

	return e("Frame", {
		Name = "JourneyDemoRoot",
		Size = UDim2.fromOffset(360, 220),
		BackgroundColor3 = Color3.fromRGB(36, 38, 44),
		BorderSizePixel = 0,
	}, {
		Corner = e("UICorner", {
			CornerRadius = UDim.new(0, 8),
		}),

		Padding = e("UIPadding", {
			PaddingTop = UDim.new(0, 16),
			PaddingBottom = UDim.new(0, 16),
			PaddingLeft = UDim.new(0, 16),
			PaddingRight = UDim.new(0, 16),
		}),

		Layout = e("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 12),
		}),

		Greeting = e("TextLabel", {
			Name = "GreetingLabel",
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold,
			TextSize = 18,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(240, 242, 248),
			Text = `Hello, {name}!`,
		}),

		Count = e("TextLabel", {
			Name = "CountLabel",
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundTransparency = 1,
			Font = Enum.Font.GothamMedium,
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(185, 195, 215),
			Text = `Count: {count}`,
		}),

		NameInput = e("TextBox", {
			Name = "NameInput",
			LayoutOrder = 3,
			Size = UDim2.new(1, 0, 0, 32),
			BackgroundColor3 = Color3.fromRGB(24, 26, 30),
			BorderSizePixel = 0,
			ClearTextOnFocus = false,
			Font = Enum.Font.Gotham,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(240, 242, 248),
			PlaceholderColor3 = Color3.fromRGB(130, 138, 154),
			PlaceholderText = "Enter a name...",
			Text = name,
			[React.Change.Text] = function(rbx: TextBox)
				setName(rbx.Text)
			end,
		}, {
			Corner = e("UICorner", {
				CornerRadius = UDim.new(0, 6),
			}),
			Padding = e("UIPadding", {
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
			}),
		}),

		Buttons = e("Frame", {
			Name = "ButtonRow",
			LayoutOrder = 4,
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundTransparency = 1,
		}, {
			Layout = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 8),
			}),

			Increment = e("TextButton", {
				Name = "IncrementButton",
				LayoutOrder = 1,
				Size = UDim2.fromOffset(120, 36),
				BackgroundColor3 = Color3.fromRGB(58, 130, 246),
				BorderSizePixel = 0,
				Font = Enum.Font.GothamBold,
				TextSize = 14,
				TextColor3 = Color3.fromRGB(255, 255, 255),
				Text = "Increment",
				[React.Event.Activated] = function()
					setCount(function(prev)
						return prev + props.step
					end)
				end,
			}, {
				Corner = e("UICorner", {
					CornerRadius = UDim.new(0, 6),
				}),
			}),

			Reset = e("TextButton", {
				Name = "ResetButton",
				LayoutOrder = 2,
				Size = UDim2.fromOffset(96, 36),
				BackgroundColor3 = Color3.fromRGB(70, 74, 86),
				BorderSizePixel = 0,
				Font = Enum.Font.GothamMedium,
				TextSize = 14,
				TextColor3 = Color3.fromRGB(240, 242, 248),
				Text = "Reset",
				[React.Event.Activated] = function()
					setCount(0)
				end,
			}, {
				Corner = e("UICorner", {
					CornerRadius = UDim.new(0, 6),
				}),
			}),
		}),
	})
end

return Flipbook.story({
	summary = "Interactive React counter and greeting card showcasing imperative Flipbook journeys with QueryDescendants selectors, relative timing, control updates, and journey-scoped actions.",
	react = React,
	reactRoblox = ReactRoblox,
	controls = {
		step = Flipbook.number(1, {
			range = NumberRange.new(1, 10),
			step = 1,
		}),
		defaultGreeting = Flipbook.string("Guest"),
	},
	story = function(props)
		return e(JourneyDemo, {
			step = props.controls.step,
			defaultGreeting = props.controls.defaultGreeting,
		})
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

				j.setControl("step", 5)

				j.wait(0.6)
				j.click('TextButton[Text = "Increment"]')
				j.expectVisible('TextLabel[Text = "Count: 6"]')

				j.typeInto("Enter a name...", "Flipbook")
				j.expectText("Hello, Flipbook!")

				j.action("recordMilestone", "Reached 6")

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
})
