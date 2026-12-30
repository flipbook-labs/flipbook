local UiFramework = require("@root/Onboarding/UiFramework")
local types = require("@root/Onboarding/types")

type FrameworkDefinition = types.FrameworkDefinition
type UiFrameworkType = types.UiFramework

local FRAMEWORK_LIST: { FrameworkDefinition } = {
	{
		id = UiFramework.Plain,
		displayName = "Plain Luau",
		summary = "Standard Roblox Instances with zero package dependencies. Works in any blank place.",
		packageSlots = {},
	},
	{
		id = UiFramework.React,
		displayName = "React",
		summary = "React Luau components rendered with ReactRoblox.",
		packageSlots = {
			{
				key = "React",
				displayName = "React",
				wallyHint = "jsdotlua/react",
				aliases = { "react" },
			},
			{
				key = "ReactRoblox",
				displayName = "ReactRoblox",
				wallyHint = "jsdotlua/react-roblox",
				aliases = { "reactroblox", "react-roblox", "react_roblox" },
			},
		},
	},
	{
		id = UiFramework.Fusion,
		displayName = "Fusion",
		summary = "Reactive Fusion components driven by live Storyteller controls.",
		packageSlots = {
			{
				key = "Fusion",
				displayName = "Fusion",
				wallyHint = "elttob/fusion",
				aliases = { "fusion" },
			},
		},
	},
	{
		id = UiFramework.Vide,
		displayName = "Vide",
		summary = "Fine-grained Vide components backed by reactive sources.",
		packageSlots = {
			{
				key = "Vide",
				displayName = "Vide",
				wallyHint = "centau/vide",
				aliases = { "vide" },
			},
		},
	},
	{
		id = UiFramework.Roact,
		displayName = "Roact",
		summary = "Classic Roact components.",
		packageSlots = {
			{
				key = "Roact",
				displayName = "Roact",
				wallyHint = "roblox/roact",
				aliases = { "roact" },
			},
		},
	},
	{
		id = UiFramework.Iris,
		displayName = "Iris",
		summary = "Immediate-mode Iris debug windows and widgets.",
		packageSlots = {
			{
				key = "Iris",
				displayName = "Iris",
				wallyHint = "michael-48/iris",
				aliases = { "iris" },
			},
		},
	},
}

local FRAMEWORK_BY_ID: { [UiFrameworkType]: FrameworkDefinition } = {}
for _, definition in FRAMEWORK_LIST do
	FRAMEWORK_BY_ID[definition.id] = definition
end

local function getFrameworkDefinition(framework: UiFrameworkType): FrameworkDefinition
	return FRAMEWORK_BY_ID[framework]
end

return {
	list = FRAMEWORK_LIST,
	get = getFrameworkDefinition,
}
