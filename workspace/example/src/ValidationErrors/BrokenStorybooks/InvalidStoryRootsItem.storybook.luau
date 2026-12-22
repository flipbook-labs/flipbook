--!nocheck
return {
	name = "Broken Storybook: Bad storyRoots Item",
	storyRoots = {
		script.Parent,
		"not-an-instance",
	},
}
