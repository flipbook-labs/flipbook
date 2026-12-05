local CoreGui = game:GetService("CoreGui")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")
local Storyteller = require("@pkg/Storyteller")

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local StorybookError = require("./StorybookError")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

type UnavailableStorybook = Storyteller.UnavailableStorybook

local PROBLEM = "Storybook failed to load"

local container: Folder
local root: ReactRoblox.RootType

beforeEach(function()
	container = Instance.new("Folder")
	container.Parent = CoreGui
	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
	container:Destroy()
end)

local function renderedText(): { string }
	local texts = {}
	for _, descendant in container:GetDescendants() do
		if descendant:IsA("TextLabel") or descendant:IsA("TextBox") then
			table.insert(texts, descendant.Text)
		end
	end
	return texts
end

local function render(source: ModuleScript)
	local unavailableStorybook: UnavailableStorybook = {
		problem = PROBLEM,
		storybook = {
			name = "Broken",
			source = source,
			loader = {} :: unknown,
			storyRoots = {},
		},
	}

	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			StorybookError = React.createElement(StorybookError, {
				unavailableStorybook = unavailableStorybook,
			}),
		}))
	end)
end

test("shows the storybook's source alongside the error", function()
	local source = Instance.new("ModuleScript")
	source.Source = "return {}"

	render(source)

	local texts = renderedText()
	expect(texts).toContain(PROBLEM)
	expect(texts).toContain("Storybook Source")

	source:Destroy()
end)

test("shows the error without the source when Source can't be read", function()
	-- Outside a plugin, reading Source throws.
	local unreadableSource = setmetatable({}, {
		__index = function(_, key)
			error(`The current thread cannot read '{key}' (lacking capability PluginOrOpenCloud)`)
		end,
	})

	-- lute-lint-ignore(no_any)
	render(unreadableSource :: any)

	local texts = renderedText()
	expect(texts).toContain(PROBLEM)
	expect(texts).never.toContain("Storybook Source")
end)
