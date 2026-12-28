local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")

local UserSettingsStore = require("@root/UserSettings/UserSettingsStore")

local useMemo = React.useMemo
local useState = React.useState
local useEffect = React.useEffect
local useSignalState = ReactCharm.useSignalState

export type ColorMode = "Dark" | "Light"

local MOCK_STUDIO = {
	ThemeChanged = Instance.new("BindableEvent").Event,
	Theme = {
		Name = "Light",
	},
}

local function useColorMode(getSettings: (() -> unknown)?): ColorMode
	local userSettingsStore = useSignalState(UserSettingsStore.get)
	local userSettings = useSignalState(userSettingsStore.getStorage)
	local readSettings: () -> unknown = getSettings or settings

	local studio: Studio = useMemo(function()
		--[[
			Outside Studio, `settings()` errors, and in emulated runtimes
			`settings().Studio` or its `Theme` can be nil. Both cases fall back
			to `MOCK_STUDIO`. Casting `readSettings()` to `any` allows reading
			its untyped `Studio` property and widens the `pcall` result so
			`MOCK_STUDIO` satisfies the `studio: Studio` annotation.
		]]
		local success, result = pcall(function()
			-- lute-lint-ignore(no_any)
			local studioSettings = (readSettings() :: any).Studio
			if studioSettings and studioSettings.Theme then
				return studioSettings
			end
			return MOCK_STUDIO
		end)

		return if success then result else MOCK_STUDIO
	end, { readSettings })

	local studioTheme, setStudioTheme = useState(studio.Theme.Name)

	local colorMode = useMemo(function(): ColorMode
		if userSettings.colorMode ~= "system" then
			if userSettings.colorMode == "dark" then
				return "Dark"
			elseif userSettings.colorMode == "light" then
				return "Light"
			end
		else
			if studioTheme == "Dark" or studioTheme == "Light" then
				return studioTheme
			end
		end
		return "Dark"
	end, { userSettings.colorMode, studioTheme } :: { unknown })

	useEffect(function(): unknown
		local conn = studio.ThemeChanged:Connect(function()
			setStudioTheme(studio.Theme.Name)
		end)

		return function()
			conn:Disconnect()
		end
	end, { studio })

	return colorMode :: ColorMode
end

return useColorMode
