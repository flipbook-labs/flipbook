local CoreGui = game:GetService("CoreGui")

local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local PlaybackApp = require("@root/UI/PlaybackApp")
local createCounterDemoTarget = require("@root/Targets/createCounterDemoTarget")
local createFlipbookTarget = require("@root/Targets/createFlipbookTarget")
local journeys = require("@root/Journeys")
local types = require("@root/types")

type AutomationHandle = PlaybackApp.AutomationHandle
type PlaybackTarget = types.PlaybackTarget

local WIDGET_ID = "PlaybackRecorder"
local WIDGET_TITLE = "Playback Recorder"
local GATEWAY_NAME = "PlaybackRecorderGateway"

local function getStudioTheme(): Foundation.Theme
	local ok, themeName = pcall(function()
		return settings().Studio.Theme.Name
	end)
	if ok and themeName == "Light" then
		return Foundation.Enums.Theme.Light
	end
	return Foundation.Enums.Theme.Dark
end

local function createPlaybackRecorderPlugin(plugin: Plugin, customTargets: { PlaybackTarget }?): () -> ()
	local targets: { PlaybackTarget } = customTargets or {
		createFlipbookTarget(),
		createCounterDemoTarget(),
	}

	local toolbar = plugin:CreateToolbar("Playback Recorder")
	local button = toolbar:CreateButton("PlaybackRecorder", "Open Playback Recorder timeline editor", "")

	local widgetInfo = DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Float, false, false, 1120, 780, 760, 560)
	local widget = plugin:CreateDockWidgetPluginGuiAsync(WIDGET_ID, widgetInfo)
	widget.Name = WIDGET_ID
	widget.Title = WIDGET_TITLE
	widget.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local root: ReactRoblox.RootType? = nil
	local automationHandle: AutomationHandle? = nil
	local connections: { RBXScriptConnection } = {}

	local function mount()
		if root then
			return
		end

		local created = ReactRoblox.createRoot(widget)
		root = created
		created:render(React.createElement(Foundation.FoundationProvider, {
			theme = getStudioTheme(),
			overlayGui = widget :: GuiBase2d,
		}, {
			App = React.createElement(PlaybackApp, {
				plugin = plugin,
				widget = widget,
				targets = targets,
				journeys = journeys,
				onReady = function(handle)
					automationHandle = handle
				end,
			}),
		}))
	end

	local function unmount()
		if root then
			root:unmount()
			root = nil
			automationHandle = nil
		end
	end

	table.insert(
		connections,
		button.Click:Connect(function()
			widget.Enabled = not widget.Enabled
		end)
	)

	table.insert(
		connections,
		widget:GetPropertyChangedSignal("Enabled"):Connect(function()
			button:SetActive(widget.Enabled)
			if widget.Enabled then
				mount()
			else
				unmount()
			end
		end)
	)

	if widget.Enabled then
		mount()
	end

	local gateway = Instance.new("BindableFunction")
	gateway.Name = GATEWAY_NAME
	gateway.OnInvoke = function(request: { action: string, journeyId: string?, startTime: number? })
		if request.action == "open" then
			widget.Enabled = true
			local waited = 0
			while (not automationHandle or widget.AbsoluteSize.X == 0) and waited < 5 do
				waited += task.wait(0.1)
			end
			-- Studio drops virtual mouse clicks if they arrive right after a
			-- DockWidgetPluginGui becomes visible.
			task.wait(1)
			return {
				isSuccess = automationHandle ~= nil,
				size = `{math.floor(widget.AbsoluteSize.X)}x{math.floor(widget.AbsoluteSize.Y)}`,
				descendants = #widget:GetDescendants(),
				state = if automationHandle then automationHandle.getState() else nil,
			}
		elseif request.action == "selectJourney" and automationHandle and request.journeyId then
			automationHandle.selectJourney(request.journeyId)
			task.wait(0.4)
			return {
				isSuccess = true,
				state = automationHandle.getState(),
			}
		elseif request.action == "play" and automationHandle then
			local isSuccess, problem = automationHandle.playFrom(request.startTime or 0)
			return {
				isSuccess = isSuccess,
				problem = problem,
				state = automationHandle.getState(),
			}
		elseif request.action == "stop" and automationHandle then
			automationHandle.stopAndReset()
			return {
				isSuccess = true,
				state = automationHandle.getState(),
			}
		elseif request.action == "close" then
			widget.Enabled = false
			return {
				isSuccess = true,
			}
		end

		return {
			isSuccess = false,
			problem = `Unknown gateway action "{request.action}"`,
		}
	end
	gateway.Parent = CoreGui

	return function()
		for _, connection in connections do
			connection:Disconnect()
		end
		unmount()
		gateway:Destroy()
		widget:Destroy()
	end
end

return createPlaybackRecorderPlugin
