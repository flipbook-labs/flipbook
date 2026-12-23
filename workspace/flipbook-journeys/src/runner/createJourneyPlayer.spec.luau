local JestGlobals = require("@pkg/JestGlobals")

local PlaybackMode = require("@root/runner/PlaybackMode")
local createJourneyPlayer = require("./createJourneyPlayer")

local expect = JestGlobals.expect
local test = JestGlobals.test

local fakeWidget = (
	{
		IsA = function(_self: unknown, className: string): boolean
			return className == "DockWidgetPluginGui"
		end,
		GetChildren = function(_self: unknown): { Instance }
			return {}
		end,
	} :: unknown
) :: DockWidgetPluginGui

local function waitUntil(predicate: () -> boolean)
	local elapsed = 0
	while not predicate() and elapsed < 3 do
		task.wait(0.02)
		elapsed += 0.02
	end
end

test("plays a journey to completion and reports its steps and duration", function()
	local resetCount = 0
	local states: { PlaybackMode.PlaybackMode } = {}
	local player = createJourneyPlayer({
		onStateChange = function(state)
			table.insert(states, state.mode)
		end,
	})

	player.play(function(j)
		j.step("First", function() end)
		j.step("Second", function() end)
	end, {
		widget = fakeWidget,
		getRoots = function()
			return {}
		end,
		resetStory = function()
			resetCount += 1
		end,
	})

	waitUntil(function()
		return player.getState().mode == PlaybackMode.Completed
	end)

	local finalState = player.getState()
	expect(resetCount).toBe(1)
	expect(finalState.mode).toBe(PlaybackMode.Completed)
	expect(#finalState.steps).toBe(2)
	expect(finalState.problem).toBeNil()
	expect(finalState.duration).toEqual(expect.any("number"))
	expect(states[1]).toBe(PlaybackMode.Playing)
	expect(states[#states]).toBe(PlaybackMode.Completed)

	player.destroy()
end)

test("records failures and resets cleanly", function()
	local player = createJourneyPlayer()

	player.play(function(j)
		j.step("Failing step", function()
			error("step failed", 0)
		end)
	end, {
		widget = fakeWidget,
		getRoots = function()
			return {}
		end,
	})

	waitUntil(function()
		return player.getState().mode == PlaybackMode.Failed
	end)

	expect(player.getState().problem).toContain("step failed")

	player.reset()
	expect(player.getState().mode).toBe(PlaybackMode.Idle)
	expect(player.getState().steps).toEqual({})
	expect(player.getState().problem).toBeNil()
	expect(player.getState().duration).toBeNil()

	player.destroy()
end)

test("updates speed and ignores callbacks after destroy", function()
	local emissionsAfterDestroy = 0
	local isDestroyed = false
	local player = createJourneyPlayer({
		onStateChange = function()
			if isDestroyed then
				emissionsAfterDestroy += 1
			end
		end,
	})

	player.setSpeed(2)
	expect(player.getState().speed).toBe(2)

	player.play(function(j)
		j.wait(0.2)
	end, {
		widget = fakeWidget,
		getRoots = function()
			return {}
		end,
	})

	isDestroyed = true
	player.destroy()
	task.wait(0.05)

	expect(emissionsAfterDestroy).toBe(0)
end)
