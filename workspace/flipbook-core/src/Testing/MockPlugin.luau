local FlipbookRuntime = require("@workspace/flipbook-runtime/src")

local MockPlugin = {}
MockPlugin.__index = MockPlugin

type Pluginlike = FlipbookRuntime.Pluginlike

local function simulateDiskAccess()
	task.wait()
	task.wait()
end

function MockPlugin.new(): Pluginlike
	local self = {
		_settings = {},
	}

	-- MockPlugin gets its methods through a metatable, which Luau can't check
	-- against the Pluginlike type that MockPlugin.new returns.
	-- lute-lint-ignore(no_any)
	return setmetatable(self, MockPlugin) :: any
end

function MockPlugin:GetSetting(settingName: string)
	simulateDiskAccess()
	return self._settings[settingName]
end

function MockPlugin:SetSetting(settingName: string, newValue: unknown)
	simulateDiskAccess()
	self._settings[settingName] = newValue
end

function MockPlugin:GetMouse()
	return {
		Icon = "rbxassetid://-1",
	}
end

function MockPlugin:OpenScript()
	error("not implemented")
end

return MockPlugin
