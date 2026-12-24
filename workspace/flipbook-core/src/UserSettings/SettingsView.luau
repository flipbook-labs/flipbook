local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local Sift = require("@pkg/Sift")

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local SettingRow = require("@root/UserSettings/SettingRow")
local TelemetrySettingRow = require("@root/UserSettings/TelemetrySettingRow")
local defaultSettings = require("@root/UserSettings/defaultSettings")
local nextLayoutOrder = require("@root/Common/nextLayoutOrder")

local AppMode = FlipbookRuntime.AppMode
local useMemo = React.useMemo

type Setting = defaultSettings.Setting
type SettingChoice = defaultSettings.SettingChoice

type SettingsGroup = {
	name: string,
	settings: { Setting },
}

local function SettingsView()
	local flipbookStore = FlipbookStoreContext.use()
	local settingsByGroup: { SettingsGroup } = useMemo(function()
		local settings = Sift.Dictionary.values(defaultSettings)

		local sorted = Sift.Array.sort(settings, function(a: Setting, b: Setting)
			return a.name < b.name
		end)

		local groups = Sift.Array.reduce(sorted, function(accumulator: { [string]: SettingsGroup }, setting: Setting)
			local group: SettingsGroup
			if accumulator[setting.group] then
				group = accumulator[setting.group]
			else
				group = {
					name = setting.group,
					settings = {},
				}
				accumulator[setting.group] = group
			end

			table.insert(group.settings, setting)

			return accumulator
		end, {})

		return Sift.Array.sort(Sift.Dictionary.values(groups), function(a: SettingsGroup, b: SettingsGroup)
			return a.name < b.name
		end)
	end, { defaultSettings })

	local children: { [string]: React.Node } = {}
	for _, group in settingsByGroup do
		children[group.name] = React.createElement(Foundation.Text, {
			tag = "auto-xy text-title-small padding-x-small padding-top-small padding-bottom-xxsmall",
			Text = group.name,
			LayoutOrder = nextLayoutOrder(),
		})

		for _, setting in group.settings do
			children[setting.name] = React.createElement(SettingRow, {
				setting = setting,
				layoutOrder = nextLayoutOrder(),
			})
		end
	end

	if flipbookStore.story.getMode() ~= AppMode.EmbeddedClient then
		children.Telemetry = React.createElement(Foundation.Text, {
			tag = "auto-xy text-title-small padding-x-small padding-top-small padding-bottom-xxsmall",
			Text = "Telemetry",
			LayoutOrder = nextLayoutOrder(),
		})
		children.TelemetrySetting = React.createElement(TelemetrySettingRow, {
			layoutOrder = nextLayoutOrder(),
		})
	end

	return React.createElement(Foundation.ScrollView, {
		tag = "size-full bg-surface-200",
		scroll = {
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.fromScale(1, 0),
			ScrollingDirection = Enum.ScrollingDirection.Y,
		},
		layout = {
			FillDirection = Enum.FillDirection.Vertical,
		},
	}, {
		Wrapper = React.createElement(Foundation.View, {
			tag = "size-full-0 auto-y col gap-small padding-small",
		}, {
			Title = React.createElement(Foundation.View, {
				LayoutOrder = nextLayoutOrder(),
				tag = "align-y-center auto-y padding-right-xsmall row size-full-0",
			}, {
				Title = React.createElement(Foundation.Text, {
					LayoutOrder = nextLayoutOrder(),
					Text = "Settings",
					tag = "auto-y size-full-0 shrink text-align-x-left text-heading-small padding-x-small padding-y-xsmall",
				}),

				Close = React.createElement(Foundation.IconButton, {
					LayoutOrder = nextLayoutOrder(),
					icon = Foundation.Enums.IconName.X,
					size = Foundation.Enums.InputSize.XSmall,
					onActivated = function()
						flipbookStore.navigation.navigateTo("Home")
					end,
					variant = Foundation.Enums.ButtonVariant.Standard,
				}),
			}),

			Settings = React.createElement(Foundation.View, {
				tag = "size-full-0 auto-y col gap-medium",
				LayoutOrder = nextLayoutOrder(),
			}, children),
		}),
	})
end

return SettingsView
