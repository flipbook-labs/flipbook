local StarterGui = game:GetService("StarterGui")

local JestGlobals = require("@pkg/JestGlobals")
local Log = require("@pkg/Log")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local LogsStore = require("@root/Logs/LogsStore")
local MockPlugin = require("@root/Testing/MockPlugin")
local RobloxProfile = require("./RobloxProfile")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local container: Folder
local root: ReactRoblox.RootType

beforeEach(function()
	container = Instance.new("Folder")
	container.Parent = StarterGui
	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
	container:Destroy()
end)

local function findUsernameLabel(): TextLabel
	local label = container:FindFirstChild("Username", true)
	assert(label and label:IsA("TextLabel"), "expected Username TextLabel to render")
	return label
end

test("hides the username while loading and fades it in once resolved", function()
	local pendingThread: thread?

	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Profile = React.createElement(RobloxProfile, {
				userId = 1,
				getUsernameAsync = function()
					pendingThread = coroutine.running()
					return coroutine.yield()
				end,
			}),
		}))
	end)

	local label = findUsernameLabel()
	expect(label.Text).toBe("")
	expect(label.TextTransparency).toBe(1)

	act(function()
		assert(pendingThread, "username lookup did not start")
		task.spawn(pendingThread, "Roblox")
	end)

	expect(label.Text).toBe("@Roblox")

	-- Wait for the 0.25s fade-in tween to complete.
	task.wait(0.35)
	expect(label.TextTransparency).toBe(0)
end)

test("ignores stale lookup results after userId changes", function()
	local threadsByUserId: { [number]: thread } = {}

	local function getUsernameAsync(userId: number): string
		threadsByUserId[userId] = coroutine.running()
		return coroutine.yield()
	end

	local function renderProfile(userId: number)
		act(function()
			root:render(React.createElement(ContextProviders, {
				plugin = MockPlugin.new(),
			}, {
				Profile = React.createElement(RobloxProfile, {
					userId = userId,
					getUsernameAsync = getUsernameAsync,
				}),
			}))
		end)
	end

	renderProfile(1)
	renderProfile(2)

	act(function()
		assert(threadsByUserId[2], "second lookup did not start")
		task.spawn(threadsByUserId[2], "SecondUser")
		assert(threadsByUserId[1], "first lookup did not start")
		task.spawn(threadsByUserId[1], "FirstUser")
	end)

	local label = findUsernameLabel()
	expect(label.Text).toBe("@SecondUser")
end)

test("logs a warning and keeps the username empty when lookup fails", function()
	local logsStore = LogsStore.get()
	local historyBefore = #logsStore.getHistory()

	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Profile = React.createElement(RobloxProfile, {
				userId = 424242,
				getUsernameAsync = function()
					error("HTTP 503 Service Unavailable")
				end,
			}),
		}))
		task.wait()
	end)

	local label = findUsernameLabel()
	expect(label.Text).toBe("")
	expect(label.TextTransparency).toBe(1)

	local historyAfter = logsStore.getHistory()
	expect(#historyAfter).toBe(historyBefore + 1)

	local latest = historyAfter[#historyAfter]
	expect(latest.LogLevel).toBe(Log.LogLevel.Warning)
	expect(tostring(latest.Args[1])).toContain("424242")
	expect(tostring(latest.Args[1])).toContain("HTTP 503 Service Unavailable")
end)
