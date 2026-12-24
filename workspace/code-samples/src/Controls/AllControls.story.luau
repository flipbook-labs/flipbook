local Flipbook = require("@pkg/Flipbook")

local controls = {
	label = "Click Me",
	isDisabled = false,
	count = Flipbook.number(3),
	textSize = Flipbook.slider(16, {
		range = NumberRange.new(8, 32),
		step = 1,
	}),
	weight = Flipbook.select({ "Light", "Regular", "Bold" }),
	alignment = Flipbook.radio({ "Left", "Center", "Right" }),
	decorations = Flipbook.multiSelect({ "Shadow", "Outline", "Glow" }),
	extras = Flipbook.check({ "Icon", "Badge" }),
	backgroundColor = Flipbook.color(Color3.fromRGB(255, 255, 255)),
	publishedAt = Flipbook.date(),
	target = Flipbook.object(),
}

type Props = {
	controls: {
		label: string,
		isDisabled: boolean,
		textSize: number,
		backgroundColor: Color3,
	},
}

return {
	summary = "One control of every type Flipbook supports",
	controls = controls,
	story = function(props: Props)
		local button = Instance.new("TextButton")
		button.Text = if props.controls.isDisabled then "Disabled" else props.controls.label
		button.TextSize = props.controls.textSize
		button.Font = Enum.Font.BuilderSansExtraBold
		button.TextColor3 = Color3.fromRGB(50, 50, 50)
		button.BackgroundColor3 = props.controls.backgroundColor
		button.AutoButtonColor = not props.controls.isDisabled
		button.BorderSizePixel = 0
		button.Size = UDim2.fromOffset(200, 40)

		button.Activated:Connect(function()
			if not props.controls.isDisabled then
				print("clicked")
			end
		end)

		return button
	end,
}
