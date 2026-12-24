local FlipbookAgents = require("@workspace/flipbook-agents/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")
local Telemetry = require(script.Parent.Parent["flipbook-telemetry"])

local AppErrorFallback = require("@root/Common/AppErrorFallback")
local ContextProviders = require("@root/Common/ContextProviders")
local ErrorBoundary = require("@root/Common/ErrorBoundary")
local FlipbookApp = require("@root/FlipbookApp")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local logger = require("@root/logger")

type AppMode = FlipbookRuntime.AppMode
type AgentController = FlipbookAgents.AgentController
type LaunchData = FlipbookRuntime.LaunchData
type Pluginlike = FlipbookRuntime.Pluginlike
type TelemetryClient = Telemetry.TelemetryClient

local AppMode = FlipbookRuntime.AppMode

export type Options = FlipbookRuntime.AppMountOptions

local function stopwatch(callback: () -> ()): string
	local start = os.clock()
	callback()
	return ("%.2fms"):format((os.clock() - start) * 1000)
end

local function createFlipbookApp(container: GuiBase2d, options: Options?)
	local root = ReactRoblox.createRoot(container)
	local appOptions: Options = options or {}
	local appPlugin = appOptions.plugin or FlipbookRuntime.defaultPlugin
	local appMode: AppMode = appOptions.mode or AppMode.PluginWidget
	local trackLifecycleTelemetry = appOptions.trackLifecycleTelemetry ~= false

	--[[
		Each mount builds a new store, so mounting again starts on Home with no
		story selected. A story comes back only when rememberLastOpenedStory is
		on and restores the last one opened. The plugin mounts the app when it
		starts and keeps it mounted while the widget is hidden, so agents
		connected through the agent gateway can still reach it. Its store
		therefore lasts until the plugin unmounts the app.
	]]
	local store: createFlipbookStore.FlipbookStore? = nil

	local reload: () -> ()

	local function createApp(): React.Node
		local newStore = createFlipbookStore({
			mode = appMode,
			plugin = appPlugin,
			launchData = appOptions.launchData,
			telemetry = appOptions.telemetry,
		})
		store = newStore

		-- FIXME: ContextProviders having an error won't fail tests. We really need
		-- a smoketest for this file
		return React.createElement(ContextProviders, {
			plugin = appPlugin,
			overlayGui = appOptions.overlayGui or container,
			mode = appMode,
			store = newStore,
			agentController = appOptions.agentController,
		}, {
			-- An error that escapes the app shows a way to reload it, instead of
			-- unmounting Flipbook until Studio restarts.
			ErrorBoundary = React.createElement(ErrorBoundary, {
				fallback = function(problem: string)
					return React.createElement(AppErrorFallback, {
						problem = problem,
						onReload = reload,
					})
				end,
			}, {
				FlipbookApp = React.createElement(FlipbookApp),
			}),
		})
	end

	reload = function()
		logger:Info("reloading app...")
		local elapsedMs = stopwatch(function()
			root:unmount()
			root:render(createApp())
		end)
		logger:Info(`reloaded app in {elapsedMs}`)
	end

	local function unmount()
		logger:Info("unmounting app...")
		local elapsedMs = stopwatch(function()
			root:unmount()
		end)
		logger:Info(`unmounted app in {elapsedMs}`)

		if store and trackLifecycleTelemetry then
			store.telemetry.capture({
				eventName = "AppClosed",
			})
		end
	end

	local function mount()
		logger:Info("mounting app...")
		local elapsedMs = stopwatch(function()
			root:render(createApp())
		end)
		logger:Info(`mounted app in {elapsedMs}`)

		if store and trackLifecycleTelemetry then
			store.telemetry.capture({
				eventName = "AppOpened",
			})
		end
	end

	local function destroy()
		logger:Info("destroying app...")
		local elapsedMs = stopwatch(unmount)
		logger:Info(`destroyed app in {elapsedMs}`)
	end

	return {
		mount = mount,
		unmount = unmount,
		reload = reload,
		destroy = destroy,
	}
end

return createFlipbookApp
