--!nocheck
return {
	stories = {
		{
			name = "BadProps",
			props = "not a dict",
			story = function()
				return Instance.new("Frame")
			end,
		},
	},
}
