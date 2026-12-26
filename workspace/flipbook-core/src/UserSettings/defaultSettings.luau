local Foundation = require("@rbxpkg/Foundation")

local constants = require("@root/constants")

local ThemeName = Foundation.Enums.ThemeName

export type SettingType = "checkbox" | "dropdown" | "number" | "pathList"

local SettingType = table.freeze({
	Checkbox = "checkbox" :: "checkbox",
	Dropdown = "dropdown" :: "dropdown",
	Number = "number" :: "number",
	PathList = "pathList" :: "pathList",
})

export type SettingGroup = "UI" | "Stories"

local SettingGroup = table.freeze({
	UI = "UI" :: "UI",
	Stories = "Stories" :: "Stories",
})

export type SettingChoice = {
	description: string,
	displayName: string,
	name: string,
}

type BaseSetting = {
	name: string,
	group: SettingGroup,
	displayName: string,
	description: string,
	settingType: SettingType,
}

type CheckboxSetting = BaseSetting & {
	settingType: "checkbox",
	value: boolean,
}

type DropdownSetting = BaseSetting & {
	settingType: "dropdown",
	choices: { SettingChoice },
}

type NumberSetting = BaseSetting & {
	settingType: "number",
	range: NumberRange?,
	value: number,
}

export type CustomDiscoveryPath = {
	path: string,
	enabled: boolean,
}

export type PathListValue = {
	disabledDefaults: { string },
	customPaths: { CustomDiscoveryPath },
}

type PathListSetting = BaseSetting & {
	settingType: "pathList",
	defaultPaths: { string },
	value: PathListValue,
}

export type Setting = CheckboxSetting | DropdownSetting | NumberSetting | PathListSetting

--[[
	local expandNodesOnStart: Setting = {
		name = "expandNodesOnStart",
		displayName = "Expand nodes on start",
		description = "Re-open the storybooks and folders from before",
		settingType = SettingType.Dropdown,
		choices = {
			{
				name = "off",
				description = "Keep all explorer nodes closed on startup",
			},
			{
				name = "all",
				description = "All explorer nodes are opened on startup",
			},
			{
				name = "lastOpened",
				description = "Reopen the nodes that were opened from previous sessions on startup",
			},
		},
	}
]]

local rememberLastOpenedStory: CheckboxSetting = {
	name = "rememberLastOpenedStory",
	group = SettingGroup.Stories,
	displayName = "Remember last opened story",
	description = "Open the last viewed story when starting",
	settingType = SettingType.Checkbox,
	value = true,
}

local discoveryPaths: PathListSetting = {
	name = "discoveryPaths",
	group = SettingGroup.Stories,
	displayName = "Storybook discovery paths",
	description = "DataModel paths Flipbook searches for Storybooks and Stories. Separate nested children with '/'.",
	settingType = SettingType.PathList,
	defaultPaths = {
		"ReplicatedStorage",
		"ReplicatedFirst",
		"StarterGui",
		"StarterPlayer",
		"ServerStorage",
		"ServerScriptService",
		"Workspace",
	},
	value = {
		disabledDefaults = {},
		customPaths = {},
	},
}

local colorMode: DropdownSetting = {
	name = "colorMode",
	group = SettingGroup.UI,
	displayName = "Color mode",
	description = "Select light or dark mode. By default, Flipbook will use the same color mode as Studio",
	settingType = SettingType.Dropdown,
	choices = {
		{
			name = "system",
			displayName = "System",
			description = "Match the color mode selected for Studio",
		},
		{
			name = "dark",
			displayName = "Dark",
			description = "Always use dark mode",
		},
		{
			name = "light",
			displayName = "Light",
			description = "Always use light mode",
		},
	},
}

local THEME_NAMES: { Foundation.ThemeName } = {
	ThemeName.Default,
	ThemeName.CircuitRush,
	ThemeName.CosmicDust,
	ThemeName.ElectricLime,
	ThemeName.HyperPlum,
	ThemeName.InfernoBlast,
	ThemeName.Kids,
	ThemeName.KineticEnergy,
	ThemeName.LavaGlow,
	ThemeName.NebulaDrift,
	ThemeName.NitroFrost,
	ThemeName.PixelPop,
	ThemeName.PolarFreeze,
	ThemeName.QuantumPulse,
	ThemeName.StarBurst,
	ThemeName.SuperCharge,
}

local themeNameChoices: { SettingChoice } = {}
for _, name in THEME_NAMES do
	table.insert(themeNameChoices, {
		name = name,
		displayName = name,
		description = `Use the {name} theme`,
	})
end

local themeName: DropdownSetting = {
	name = "themeName",
	group = SettingGroup.UI,
	displayName = "Theme",
	description = "Select the app theme that Flipbook and stories render with",
	settingType = SettingType.Dropdown,
	choices = themeNameChoices,
}

local sidebarWidth: NumberSetting = {
	group = SettingGroup.UI,
	name = "sidebarWidth",
	displayName = "Sidebar panel width",
	description = `The default width (in pixels) of the sidebar. This can be between {constants.SIDEBAR_MIN_WIDTH}-{constants.SIDEBAR_MAX_WIDTH} px`,
	settingType = SettingType.Number,
	range = NumberRange.new(constants.SIDEBAR_MIN_WIDTH, constants.SIDEBAR_MAX_WIDTH),
	value = constants.SIDEBAR_INITIAL_WIDTH,
}

local controlsHeight: NumberSetting = {
	group = SettingGroup.UI,
	name = "controlsHeight",
	displayName = "Controls panel height",
	description = `The default height (in pixels) of the 'Controls' panel. This can be between {constants.CONTROLS_MIN_HEIGHT}-{constants.CONTROLS_MAX_HEIGHT} px`,
	settingType = SettingType.Number,
	range = NumberRange.new(constants.CONTROLS_MIN_HEIGHT, constants.CONTROLS_MAX_HEIGHT),
	value = constants.CONTROLS_INITIAL_HEIGHT,
}

local settings = {
	-- expandNodesOnStart = expandNodesOnStart,
	discoveryPaths = discoveryPaths,
	rememberLastOpenedStory = rememberLastOpenedStory,
	colorMode = colorMode,
	themeName = themeName,
	sidebarWidth = sidebarWidth,
	controlsHeight = controlsHeight,
}

export type Settings = typeof(settings)

return settings
