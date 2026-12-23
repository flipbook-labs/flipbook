local RunService = game:GetService("RunService")

if RunService:IsRunning() or not RunService:IsEdit() then
	return
end

if _G.BUILD_CHANNEL == "development" then
	_G.__DEV__ = true
end

-- Lute's unused_variable lint doesn't count writing a property as a use.
-- lute-lint-ignore(unused_variable)
local Charm = require("@pkg/Charm")
local FlipbookCore = require("@workspace/flipbook-core/src")

local PLUGIN_NAME = "Flipbook" .. if _G.BUILD_CHANNEL == "development" then ` [{_G.BUILD_HASH}]` else ""

--[[
	Normally we want this to be `true` but there is a really nasty bug in
	Storyteller that is causing story previewing to crash. Relating to "attempt
	to modify a readonly table"

	This means Storyteller is doing something it shouldn't that is violating
	immutability, _but_ everything seems to work fine in practice, so we're
	accepting the tradeoff of having Flipbook work in the shortterm while the
	evil state bug will lurk in the shadows until it reveals itself (or we
	remove this line, whichever comes first)

	Track the issue here:

	https://github.com/flipbook-labs/storyteller/issues/100
]]
Charm.flags.frozen = false

local toolbar = plugin:CreateToolbar(PLUGIN_NAME)

local info = DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Float, false, false, 1024, 576)

local widget = plugin:CreateDockWidgetPluginGuiAsync(PLUGIN_NAME, info)
widget.Name = PLUGIN_NAME
widget.Title = PLUGIN_NAME
widget.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local button = toolbar:CreateButton(PLUGIN_NAME, "Open story view", FlipbookCore.FLIPBOOK_LOGO)

-- FlipbookCore takes a Pluginlike table so tests can pass a mock, and Luau
-- can't check Studio's Plugin class against that table type.
-- lute-lint-ignore(no_any)
local flipbookPlugin = FlipbookCore.createFlipbookPlugin(plugin :: any, widget, button)

plugin.Unloading:Connect(flipbookPlugin.destroy)

--[[
	Dev builds (`BUILD_CHANNEL` is "development") expose a second gateway that
	runs the `.studio.spec` modules, for `lute run test --studio`. The test
	runner is a dev-only workspace member that production builds leave out, so
	it's looked up here rather than required by path, which the build would
	fail to resolve.
]]
if _G.BUILD_CHANNEL == "development" then
	local testRunnerModule = script.Parent.workspace:FindFirstChild("test-runner")
	if testRunnerModule and testRunnerModule:IsA("ModuleScript") then
		type TestRunner = {
			createTestGateway: (plugin: Plugin) -> () -> (),
		}
		local TestRunner = (require :: (module: ModuleScript) -> unknown)(testRunnerModule) :: TestRunner
		plugin.Unloading:Connect(TestRunner.createTestGateway(plugin))
	end
end
