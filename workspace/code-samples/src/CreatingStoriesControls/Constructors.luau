local Flipbook = require("@pkg/Flipbook")

local booleanControl = Flipbook.boolean(false)
local selectControl = Flipbook.select({ "Small", "Medium", "Large" }, {
	default = "Medium",
})

return {
	booleanControl = booleanControl,
	selectControl = selectControl,
}
