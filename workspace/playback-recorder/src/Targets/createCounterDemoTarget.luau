local types = require("@root/types")

type ActionArgs = types.ActionArgs
type CustomActionDefinition = types.CustomActionDefinition
type MountedTarget = types.MountedTarget
type PlaybackTarget = types.PlaybackTarget

local function addCorner(parent: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = parent
end

local function createCounterDemoTarget(): PlaybackTarget
	return {
		id = "counter-demo",
		name = "Counter Demo (Standalone UI)",
		mount = function(container: Frame, _overlayGui: GuiBase2d): MountedTarget
			local count = 0
			local title = "Counter Demo"

			local root = Instance.new("Frame")
			root.Name = "CounterDemo"
			root.Size = UDim2.fromScale(1, 1)
			root.BackgroundColor3 = Color3.fromRGB(30, 34, 44)
			root.BorderSizePixel = 0
			root.Parent = container

			local layout = Instance.new("UIListLayout")
			layout.FillDirection = Enum.FillDirection.Vertical
			layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			layout.VerticalAlignment = Enum.VerticalAlignment.Center
			layout.Padding = UDim.new(0, 12)
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Parent = root

			local heading = Instance.new("TextLabel")
			heading.Size = UDim2.fromOffset(320, 32)
			heading.BackgroundTransparency = 1
			heading.Font = Enum.Font.BuilderSansBold
			heading.TextSize = 22
			heading.TextColor3 = Color3.fromRGB(240, 244, 250)
			heading.Text = title
			heading.LayoutOrder = 1
			heading.Parent = root

			local countLabel = Instance.new("TextLabel")
			countLabel.Size = UDim2.fromOffset(220, 36)
			countLabel.BackgroundTransparency = 1
			countLabel.Font = Enum.Font.RobotoMono
			countLabel.TextSize = 26
			countLabel.TextColor3 = Color3.fromRGB(110, 212, 160)
			countLabel.Text = "Count: 0"
			countLabel.LayoutOrder = 2
			countLabel.Parent = root

			local function render()
				heading.Text = title
				countLabel.Text = `Count: {count}`
			end

			local buttonRow = Instance.new("Frame")
			buttonRow.Size = UDim2.fromOffset(260, 36)
			buttonRow.BackgroundTransparency = 1
			buttonRow.LayoutOrder = 3
			buttonRow.Parent = root

			local rowLayout = Instance.new("UIListLayout")
			rowLayout.FillDirection = Enum.FillDirection.Horizontal
			rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			rowLayout.Padding = UDim.new(0, 10)
			rowLayout.Parent = buttonRow

			local incButton = Instance.new("TextButton")
			incButton.Size = UDim2.fromOffset(115, 34)
			incButton.BackgroundColor3 = Color3.fromRGB(58, 126, 232)
			incButton.TextColor3 = Color3.fromRGB(255, 255, 255)
			incButton.Font = Enum.Font.BuilderSansBold
			incButton.TextSize = 14
			incButton.Text = "Increment"
			incButton.Parent = buttonRow
			addCorner(incButton)

			incButton.Activated:Connect(function()
				count += 1
				render()
			end)

			local resetButton = Instance.new("TextButton")
			resetButton.Size = UDim2.fromOffset(105, 34)
			resetButton.BackgroundColor3 = Color3.fromRGB(70, 76, 92)
			resetButton.TextColor3 = Color3.fromRGB(240, 244, 250)
			resetButton.Font = Enum.Font.BuilderSansMedium
			resetButton.TextSize = 14
			resetButton.Text = "Reset"
			resetButton.Parent = buttonRow
			addCorner(resetButton)

			resetButton.Activated:Connect(function()
				count = 0
				render()
			end)

			local titleBox = Instance.new("TextBox")
			titleBox.Size = UDim2.fromOffset(260, 34)
			titleBox.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
			titleBox.TextColor3 = Color3.fromRGB(240, 244, 250)
			titleBox.PlaceholderColor3 = Color3.fromRGB(130, 138, 155)
			titleBox.PlaceholderText = "Rename counter..."
			titleBox.Font = Enum.Font.BuilderSans
			titleBox.TextSize = 14
			titleBox.Text = ""
			titleBox.ClearTextOnFocus = false
			titleBox.LayoutOrder = 4
			titleBox.Parent = root
			addCorner(titleBox)

			titleBox:GetPropertyChangedSignal("Text"):Connect(function()
				title = if titleBox.Text ~= "" then titleBox.Text else "Counter Demo"
				render()
			end)

			local actions: { CustomActionDefinition } = {
				{
					name = "setCount",
					label = "Set Count",
					description = "Sets the counter value directly from an external action.",
					defaultArgs = {
						value = "10",
					},
					run = function(args: ActionArgs)
						count = tonumber(args.value) or 0
						render()
					end,
				},
			}

			return {
				destroy = function()
					root:Destroy()
				end,
				actions = actions,
			}
		end,
	}
end

return createCounterDemoTarget
