--!nocheck
local UILabs = require("@pkg/UILabs")

return {
	controls = {
		group = UILabs.ControlGroup({
			toggle = UILabs.Boolean(false),
		}),
		offset = {
			EntryType = "Control",
			Type = "Vector3",
		},
	},
	story = function()
		return Instance.new("Frame")
	end,
}
