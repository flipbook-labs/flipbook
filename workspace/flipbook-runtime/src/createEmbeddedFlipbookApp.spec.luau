local CoreGui = game:GetService("CoreGui")

local JestGlobals = require("@pkg/JestGlobals")

local AppMode = require("@root/AppMode")
local createEmbeddedFlipbookApp = require("@root/createEmbeddedFlipbookApp")
local types = require("@root/types")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

type AppHandle = types.AppHandle
type AppMountOptions = types.AppMountOptions

local GATEWAY_NAME = "FlipbookAgentGateway"

local container: Folder
local screenGui: ScreenGui
local host: AppHandle?

beforeEach(function()
	container = Instance.new("Folder")
	container.Parent = CoreGui

	screenGui = Instance.new("ScreenGui")
	screenGui.Parent = container

	host = nil
end)

afterEach(function()
	if host then
		host.destroy()
		host = nil
	end
	container:Destroy()
end)

test("mounts with EmbeddedClient options, publishes the gateway, and cleans up on destroy", function()
	local receivedOptions: AppMountOptions?
	local mountCount = 0
	local reloadCount = 0
	local destroyCount = 0

	host = createEmbeddedFlipbookApp(screenGui, {
		search = "Button",
		story = "Example/Button",
	}, {
		createApp = function(_target, options)
			receivedOptions = options
			return {
				mount = function()
					mountCount += 1
				end,
				unmount = function() end,
				reload = function()
					reloadCount += 1
				end,
				destroy = function()
					destroyCount += 1
				end,
			}
		end,
	})

	expect(mountCount).toBe(1)
	assert(receivedOptions, "expected createApp to receive options")
	expect(receivedOptions.mode).toBe(AppMode.EmbeddedClient)
	expect(receivedOptions.overlayGui).toBe(screenGui)
	expect(receivedOptions.launchData).toEqual({
		search = "Button",
		story = "Example/Button",
	})
	expect(container:FindFirstChild(GATEWAY_NAME)).never.toBeNil()

	assert(host, "expected host")
	host.reload()
	expect(reloadCount).toBe(1)

	host.destroy()
	host = nil

	expect(destroyCount).toBe(1)
	expect(container:FindFirstChild(GATEWAY_NAME)).toBeNil()
end)

test("throws when the ScreenGui has no parent", function()
	screenGui.Parent = nil

	expect(function()
		createEmbeddedFlipbookApp(screenGui, nil, {
			createApp = function()
				return {
					mount = function() end,
					unmount = function() end,
					reload = function() end,
					destroy = function() end,
				}
			end,
		})
	end).toThrow("embedded ScreenGui must be parented")
end)
