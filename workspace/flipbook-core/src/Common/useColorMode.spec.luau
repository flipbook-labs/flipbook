local JestGlobals = require("@pkg/JestGlobals")

local renderHook = require("@root/Testing/renderHook")

local useColorMode = require("./useColorMode")

local expect = JestGlobals.expect
local test = JestGlobals.test

test("gets the current color mode", function()
	local getColorMode = renderHook(function()
		return useColorMode()
	end)

	expect(getColorMode()).toBe("Light")
end)

test("uses Studio.Theme when Studio settings are complete", function()
	local themeChanged = Instance.new("BindableEvent")

	local getColorMode = renderHook(function()
		return useColorMode(function()
			return {
				Studio = {
					Theme = {
						Name = "Dark",
					},
					ThemeChanged = themeChanged.Event,
				},
			}
		end)
	end)

	expect(getColorMode()).toBe("Dark")

	themeChanged:Destroy()
end)

test("falls back to Light when settings().Studio is nil", function()
	local getColorMode = renderHook(function()
		return useColorMode(function()
			return {}
		end)
	end)

	expect(getColorMode()).toBe("Light")
end)

test("falls back to Light when settings().Studio.Theme is nil", function()
	local themeChanged = Instance.new("BindableEvent")

	local getColorMode = renderHook(function()
		return useColorMode(function()
			return {
				Studio = {
					ThemeChanged = themeChanged.Event,
				},
			}
		end)
	end)

	expect(getColorMode()).toBe("Light")

	themeChanged:Destroy()
end)

test("falls back to Light when settings() errors", function()
	local getColorMode = renderHook(function()
		return useColorMode(function()
			error("settings unavailable")
		end)
	end)

	expect(getColorMode()).toBe("Light")
end)
