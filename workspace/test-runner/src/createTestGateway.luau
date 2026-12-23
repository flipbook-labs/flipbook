local HttpService = game:GetService("HttpService")

local AgentGateway = require("@pkg/AgentGateway")

local constants = require("@root/constants")
local runStudioTests = require("@root/runStudioTests")

type TestContext = {
	getTestWidget: () -> DockWidgetPluginGui,
}

type Action = AgentGateway.Action<TestContext>

local WIDGET_SETTLE_SECONDS = 1

local CONFIG: AgentGateway.Config = {
	name = constants.TEST_GATEWAY_NAME,
	protocolVersion = 1,
}

local runTestsAction: Action = {
	name = "runTests",
	title = "Run Studio Tests",
	description = "Run Flipbook's .studio.spec modules with Jest and return a summary of the results.",
	inputSchema = {
		type = "object",
		properties = {
			testPathPattern = {
				type = "string",
				description = "Only run specs whose path matches this Jest pattern",
			},
		} :: { [string]: unknown },
	},
	run = function(context, rawParams)
		local params: { [string]: unknown } = if type(rawParams) == "table"
			then rawParams :: { [string]: unknown }
			else {}
		if params.testPathPattern ~= nil and type(params.testPathPattern) ~= "string" then
			error("testPathPattern must be a string")
		end
		local testPathPattern = params.testPathPattern :: string?

		--[[
			Specs need the widget shown before they can send input to it, since
			a widget that has never been shown has no size. Having a size isn't
			enough, though. In Studio 0.749, the first click right after the
			widget appeared sometimes lost its release, and waiting a second
			after showing the widget stopped that.
		]]
		local widget = context.getTestWidget()
		widget.Enabled = true
		task.wait(WIDGET_SETTLE_SECONDS)
		local ok, summary = pcall(runStudioTests, {
			testPathPattern = testPathPattern,
		})
		widget.Enabled = false

		if not ok then
			error(summary, 0)
		end
		return summary
	end,
}

--[[
	Exposes `runTests` through an AgentGateway in `CoreGui`, where a script
	run with Studio's `--task RunScript` can call it. Those scripts have the
	command bar's permissions, which can't create a plugin widget. Running the
	specs here, inside the plugin, lets them render into a widget of their own.

	The widget is created the first time specs run. Returns a function that
	removes the gateway and the widget.
]]
local function createTestGateway(plugin: Plugin): () -> ()
	local widget: DockWidgetPluginGui? = nil

	local context: TestContext = {
		getTestWidget = function()
			if widget then
				return widget
			end

			--[[
				Studio saves a widget's layout under its ID and restores it the
				next time a widget with that ID is created. Someone who docks,
				resizes, or closes the test widget would change every later run,
				and one layout left it with no size at all. A new ID each run
				means the widget always opens floating at this size.
			]]
			local info = DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Float, false, true, 800, 600)
			local widgetId = `{constants.TEST_WIDGET_NAME}-{HttpService:GenerateGUID(false)}`
			local newWidget = plugin:CreateDockWidgetPluginGuiAsync(widgetId, info)
			newWidget.Name = constants.TEST_WIDGET_NAME
			newWidget.Title = "Flipbook Tests"
			newWidget.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			widget = newWidget
			return newWidget
		end,
	}

	local registry = AgentGateway.createActionRegistry(CONFIG, context, { runTestsAction })
	local removeGateway = AgentGateway.createGateway(registry, CONFIG)

	return function()
		removeGateway()
		if widget then
			widget:Destroy()
		end
	end
end

return createTestGateway
