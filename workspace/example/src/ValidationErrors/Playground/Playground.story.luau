--!nocheck
-- Interactive playground: edit or uncomment any broken control below in Studio
-- to see how Flipbook displays validation errors and recovers when fixed.
local Storyteller = require("@pkg/Storyteller")

local function renderPreview(props)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromOffset(360, 100)
	label.BackgroundColor3 = props.controls.tint
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextWrapped = true
	label.Text = `{props.controls.title} | count={props.controls.count} | size={props.controls.size}`
	return label
end

return {
	name = "Playground (Edit Me)",
	summary = "Valid story with commented-out validation error examples you can toggle in Studio.",
	controls = {
		title = "Hello Flipbook",
		enabled = Storyteller.createBooleanControl(true),
		count = Storyteller.createNumberControl(50, NumberRange.new(0, 100), 5),
		tint = Storyteller.createColorControl(Color3.fromRGB(45, 110, 210)),
		size = Storyteller.createSelectControl({ "Small", "Medium", "Large" }, { default = "Medium" }),

		--[[
			Uncomment any line below to trigger a readable validation error:
			badRange = { type = "Number", default = -10, range = NumberRange.new(0, 100) },
			badFieldType = { type = "Boolean", default = "yes" },
			badSelectDefault = { type = "Select", items = { "A", "B" }, default = "C" },
			unknownType = { type = "Dropdown", items = { "A", "B" } },
			missingType = { min = 0, max = 10 },
			unsupportedValue = Vector3.new(1, 2, 3),
			mixedLegacy = { "Small", "Medium", "Large" },
		]]
	},
	story = renderPreview,
}
