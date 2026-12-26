local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Sift = require("@pkg/Sift")

local PathListSetting = require("@root/UserSettings/PathListSetting")
local UserSettingsStore = require("@root/UserSettings/UserSettingsStore")
local defaultSettings = require("@root/UserSettings/defaultSettings")
local useBrandAccent = require("@root/Common/useBrandAccent")

local useSignalState = ReactCharm.useSignalState
local useCallback = React.useCallback
local useMemo = React.useMemo

type Setting = defaultSettings.Setting
type SettingChoice = defaultSettings.SettingChoice

export type Props = {
	setting: Setting,
	layoutOrder: number?,
}

local function SettingRow(props: Props)
	local brandAccent = useBrandAccent()
	local userSettingsStore = useSignalState(UserSettingsStore.get)
	local userSettings = useSignalState(userSettingsStore.getStorage)
	local hasBeenChanged = not userSettingsStore.isSettingDefault(props.setting.name)

	local setSetting = useCallback(function(newValue: unknown)
		userSettingsStore.setStorage(function(prev)
			return Sift.Dictionary.join(prev, {
				[props.setting.name] = newValue,
			})
		end)
	end, { userSettingsStore.setStorage, props.setting } :: { unknown })

	local optionElement = useMemo(
		function(): React.Node
			local value = userSettings[props.setting.name]

			if props.setting.settingType == "checkbox" then
				return React.createElement(Foundation.Checkbox, {
					label = props.setting.displayName,
					hint = props.setting.description,
					isChecked = value,
					onActivated = setSetting,
				})
			elseif props.setting.settingType == "dropdown" then
				local items = Sift.List.map(
					props.setting.choices,
					function(choice: SettingChoice): Foundation.DropdownItem
						return {
							id = choice.name,
							text = choice.displayName,
						}
					end
				)

				return React.createElement(Foundation.Dropdown.Root, {
					label = props.setting.displayName,
					hint = props.setting.description,
					value = value,
					items = items,
					onItemChanged = setSetting,
				})
			elseif props.setting.settingType == "number" then
				return React.createElement(Foundation.NumberInput, {
					value = value,
					label = props.setting.displayName,
					hint = props.setting.description,
					step = 10,
					maximum = if props.setting.range then props.setting.range.Max else nil,
					minimum = if props.setting.range then props.setting.range.Min else nil,
					onChanged = setSetting,
				})
			elseif props.setting.settingType == "pathList" then
				return React.createElement(PathListSetting, {
					label = props.setting.displayName,
					hint = props.setting.description,
					value = value,
					defaultPaths = props.setting.defaultPaths,
					isDefault = not hasBeenChanged,
					onChanged = setSetting,
				})
			end
			error(`no handling for setting type {props.setting.settingType}`)
		end,
		{
			props.setting,
			userSettings,
			hasBeenChanged,
			setSetting,
		} :: { unknown }
	)

	local wrapperTag = if props.setting.settingType == "pathList"
		then "size-full-0 auto-y padding-x-medium"
		else "auto-xy padding-x-medium"

	return React.createElement(Foundation.View, {
		tag = "size-full-0 auto-y",
		LayoutOrder = props.layoutOrder,
	}, {
		ChangedIndicator = if hasBeenChanged
			then React.createElement(Foundation.View, {
				tag = "size-50-full",
				backgroundStyle = brandAccent,
			})
			else nil,

		OptionWrapper = React.createElement(Foundation.View, {
			tag = wrapperTag,
		}, {
			Option = optionElement,
		}),
	})
end

return SettingRow
