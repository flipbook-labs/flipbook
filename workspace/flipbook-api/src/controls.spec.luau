local JestGlobals = require("@pkg/JestGlobals")
local Storyteller = require("@pkg/Storyteller")

local Flipbook = require("@root")

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local test = JestGlobals.test

describe("ControlType", function()
	test("matches every control type exported by Storyteller", function()
		expect(Flipbook.ControlType).toEqual(Storyteller.ControlType)
		expect(table.isfrozen(Flipbook.ControlType)).toBe(true)
	end)
end)

describe("primitive controls", function()
	test("builds boolean controls with and without a default", function()
		expect(Flipbook.boolean()).toEqual({
			type = "Boolean",
		})
		expect(Flipbook.boolean(true)).toEqual({
			type = "Boolean",
			default = true,
		})
		expect(Flipbook.boolean(false)).toEqual({
			type = "Boolean",
			default = false,
		})
	end)

	test("builds string controls with and without a default", function()
		expect(Flipbook.string()).toEqual({
			type = "String",
		})
		expect(Flipbook.string("hello")).toEqual({
			type = "String",
			default = "hello",
		})
	end)

	test("builds number controls with default, range, and step options", function()
		expect(Flipbook.number()).toEqual({
			type = "Number",
		})
		expect(Flipbook.number(5)).toEqual({
			type = "Number",
			default = 5,
		})
		expect(Flipbook.number(5, {
			range = NumberRange.new(0, 10),
			step = 1,
		})).toEqual({
			type = "Number",
			default = 5,
			range = NumberRange.new(0, 10),
			step = 1,
		})
		expect(Flipbook.number(nil, {
			step = 0.25,
		})).toEqual({
			type = "Number",
			step = 0.25,
		})
	end)

	test("allows number defaults on the exact min and max bounds", function()
		local range = NumberRange.new(0, 10)
		expect(Flipbook.number(0, { range = range }).default).toBe(0)
		expect(Flipbook.number(10, { range = range }).default).toBe(10)
	end)

	test("builds slider controls with default, range, and step options", function()
		expect(Flipbook.slider()).toEqual({
			type = "Slider",
		})
		expect(Flipbook.slider(2, {
			step = 0.5,
		})).toEqual({
			type = "Slider",
			default = 2,
			step = 0.5,
		})
		expect(Flipbook.slider(50, {
			range = NumberRange.new(0, 100),
			step = 5,
		})).toEqual({
			type = "Slider",
			default = 50,
			range = NumberRange.new(0, 100),
			step = 5,
		})
	end)

	test("allows slider defaults on the exact min and max bounds", function()
		local range = NumberRange.new(-5, 5)
		expect(Flipbook.slider(-5, { range = range }).default).toBe(-5)
		expect(Flipbook.slider(5, { range = range }).default).toBe(5)
	end)
end)

describe("Roblox datatype controls", function()
	test("builds color controls from Color3 values and hex strings", function()
		local rgb = Color3.fromRGB(255, 100, 100)

		expect(Flipbook.color()).toEqual({
			type = "Color",
		})
		expect(Flipbook.color(rgb)).toEqual({
			type = "Color",
			default = rgb,
		})
		expect(Flipbook.color("#ff6464")).toEqual({
			type = "Color",
			default = Color3.fromHex("#ff6464"),
		})
		expect(Flipbook.color("#333")).toEqual({
			type = "Color",
			default = Color3.fromHex("#333"),
		})
	end)

	test("builds date controls from DateTime values and ISO date strings", function()
		local timestamp = DateTime.fromUniversalTime(2025, 6, 15, 12, 30, 0)

		expect(Flipbook.date()).toEqual({
			type = "Date",
		})
		expect(Flipbook.date(timestamp)).toEqual({
			type = "Date",
			default = timestamp,
		})
		expect(Flipbook.date("2025-06-15T12:30:00Z")).toEqual({
			type = "Date",
			default = timestamp,
		})
		expect(Flipbook.date("3000-01-01")).toEqual({
			type = "Date",
			default = DateTime.fromIsoDate("3000-01-01"),
		})
	end)

	test("builds object controls with and without a default Instance", function()
		local folder = Instance.new("Folder")

		expect(Flipbook.object()).toEqual({
			type = "Object",
		})
		expect(Flipbook.object(folder)).toEqual({
			type = "Object",
			default = folder,
		})

		folder:Destroy()
	end)
end)

describe("list controls", function()
	test("builds select and radio controls with items and options", function()
		local items = {
			Enum.Font.BuilderSans,
			Enum.Font.BuilderSansBold,
		}
		local function formatFont(font: Enum.Font): string
			return font.Name
		end
		local function sortFonts(a: Enum.Font, b: Enum.Font): boolean
			return a.Name < b.Name
		end

		expect(Flipbook.select(items)).toEqual({
			type = "Select",
			items = items,
		})
		expect(Flipbook.select(items, {
			default = Enum.Font.BuilderSansBold,
			tostring = formatFont,
			sort = sortFonts,
		})).toEqual({
			type = "Select",
			items = items,
			default = Enum.Font.BuilderSansBold,
			tostring = formatFont,
			sort = sortFonts,
		})

		expect(Flipbook.radio(items)).toEqual({
			type = "Radio",
			items = items,
		})
		expect(Flipbook.radio(items, {
			default = Enum.Font.BuilderSans,
			tostring = formatFont,
			sort = sortFonts,
		})).toEqual({
			type = "Radio",
			items = items,
			default = Enum.Font.BuilderSans,
			tostring = formatFont,
			sort = sortFonts,
		})
	end)

	test("builds multiSelect and check controls with items and options", function()
		local items = { "Cool", "Cute", "Quirky" }
		local function formatTag(tag: string): string
			return tag:upper()
		end
		local function sortTags(a: string, b: string): boolean
			return a < b
		end

		expect(Flipbook.multiSelect(items)).toEqual({
			type = "MultiSelect",
			items = items,
		})
		expect(Flipbook.multiSelect(items, {
			default = { "Cool", "Quirky" },
			tostring = formatTag,
			sort = sortTags,
		})).toEqual({
			type = "MultiSelect",
			items = items,
			default = { "Cool", "Quirky" },
			tostring = formatTag,
			sort = sortTags,
		})

		expect(Flipbook.check(items)).toEqual({
			type = "Check",
			items = items,
		})
		expect(Flipbook.check(items, {
			default = { "Cute" },
			tostring = formatTag,
			sort = sortTags,
		})).toEqual({
			type = "Check",
			items = items,
			default = { "Cute" },
			tostring = formatTag,
			sort = sortTags,
		})
	end)
end)

describe("validation", function()
	test("throws when a number or slider default falls outside its range", function()
		expect(function()
			Flipbook.number(-1, { range = NumberRange.new(0, 10) })
		end).toThrow()

		expect(function()
			Flipbook.number(11, { range = NumberRange.new(0, 10) })
		end).toThrow()

		expect(function()
			Flipbook.slider(-1, { range = NumberRange.new(0, 10) })
		end).toThrow()

		expect(function()
			Flipbook.slider(11, { range = NumberRange.new(0, 10) })
		end).toThrow()
	end)

	test("throws when a primitive or Roblox datatype default has the wrong type", function()
		local invalidString: unknown = "yes"
		local invalidNumber: unknown = 123

		expect(function()
			Flipbook.boolean(invalidString :: boolean)
		end).toThrow()

		expect(function()
			Flipbook.string(invalidNumber :: string)
		end).toThrow()

		expect(function()
			Flipbook.number(invalidString :: number)
		end).toThrow()

		expect(function()
			Flipbook.slider(invalidString :: number)
		end).toThrow()

		expect(function()
			Flipbook.color(invalidNumber :: Color3)
		end).toThrow()

		expect(function()
			Flipbook.date(invalidNumber :: DateTime)
		end).toThrow()

		expect(function()
			Flipbook.object(invalidString :: Instance)
		end).toThrow()
	end)

	test("throws on malformed hex colors and ISO date strings", function()
		expect(function()
			Flipbook.color("not-a-color")
		end).toThrow()

		expect(function()
			Flipbook.date("not-a-date")
		end).toThrow("invalid ISO date")
	end)

	test("throws when list control defaults are missing from items", function()
		expect(function()
			Flipbook.select({ "A", "B" }, { default = "C" })
		end).toThrow()

		expect(function()
			Flipbook.radio({ "A", "B" }, { default = "C" })
		end).toThrow()

		expect(function()
			Flipbook.multiSelect({ "A", "B" }, { default = { "A", "C" } })
		end).toThrow()

		expect(function()
			Flipbook.check({ "A", "B" }, { default = { "A", "C" } })
		end).toThrow()
	end)

	test("throws when list control items, callbacks, or multi defaults are invalid", function()
		local dictionaryItems: unknown = { a = "A", b = "B" }
		local unsupportedItems: unknown = { {} }
		local invalidCallback: unknown = "not-a-function"
		local dictionaryDefault: unknown = { a = "A" }
		local stringDefault: unknown = "A"

		expect(function()
			Flipbook.select(dictionaryItems :: { string })
		end).toThrow()

		expect(function()
			Flipbook.select(unsupportedItems :: { unknown })
		end).toThrow()

		expect(function()
			Flipbook.select({ "A", "B" }, {
				tostring = invalidCallback :: (item: string) -> string,
			})
		end).toThrow()

		expect(function()
			Flipbook.radio({ "A", "B" }, {
				sort = invalidCallback :: (a: string, b: string) -> boolean,
			})
		end).toThrow()

		expect(function()
			Flipbook.multiSelect({ "A", "B" }, {
				default = dictionaryDefault :: { string },
			})
		end).toThrow()

		expect(function()
			Flipbook.check({ "A", "B" }, {
				default = stringDefault :: { string },
			})
		end).toThrow()
	end)
end)

describe("authoring helpers", function()
	test("returns the exact table passed to story, storybook, and storyGroup", function()
		local journeys: Flipbook.StoryJourneys = {
			smoke = function() end,
		}
		local storyDef = Flipbook.story({
			name = "Button",
			summary = "A sample story",
			controls = {
				text = Flipbook.string("Click Me"),
				size = Flipbook.select({ "Small", "Medium", "Large" }, {
					default = "Medium",
				}),
				isDisabled = false,
			},
			journeys = journeys,
			story = function(props)
				local button = Instance.new("TextButton")
				button.Text = props.controls.text
				return button
			end,
		})

		expect(Flipbook.story(storyDef)).toBe(storyDef)
		expect(storyDef.journeys).toBe(journeys)

		local rootFolder = Instance.new("Folder")
		local storybookDef = Flipbook.storybook({
			name = "Sample",
			storyRoots = { rootFolder },
		})

		expect(Flipbook.storybook(storybookDef)).toBe(storybookDef)
		rootFolder:Destroy()

		local groupDef = Flipbook.storyGroup({
			name = "Buttons",
			controls = {
				isDisabled = Flipbook.boolean(false),
			},
			journeys = journeys,
			stories = {
				Primary = storyDef,
			},
		})

		expect(Flipbook.storyGroup(groupDef)).toBe(groupDef)
		expect(groupDef.journeys).toBe(journeys)
	end)

	test("supports typed controls, unparameterized list controls, theme props, and functional stories", function()
		type ButtonControls = {
			label: string,
			count: number,
		}

		local checkControl = Flipbook.check({ Enum.Font.BuilderSans, Enum.Font.Code }, {
			default = { Enum.Font.BuilderSans },
		})
		local unparameterizedCheck: Flipbook.CheckControl = checkControl
		expect(unparameterizedCheck.default).toEqual({ Enum.Font.BuilderSans })

		local renderedSummary = ""
		local mountedStory = Flipbook.story({
			controls = {
				label = Flipbook.string("Hello"),
				count = Flipbook.number(1),
			},
			journeys = {
				smoke = function() end,
			},
			story = function(target: Instance, props: Flipbook.StoryProps<ButtonControls>)
				local theme: Flipbook.StudioTheme = props.colorMode or props.themeName or "Light"
				renderedSummary =
					`{target.Name}:{props.container.Name}:{props.controls.label:upper()}:{props.controls.count + 1}:{theme}`
				return function() end
			end,
		})

		local noCleanupStory = Flipbook.story({
			story = function(target: Instance, _props: Flipbook.StoryProps)
				target.Name = "Mounted"
			end,
		})

		local target = Instance.new("Folder")
		target.Name = "Target"
		local container = Instance.new("Frame")
		container.Name = "Container"

		local mountFn =
			mountedStory.story :: (target: Instance, props: Flipbook.StoryProps<ButtonControls>) -> (() -> ())?
		local cleanup = mountFn(target, {
			container = container,
			controls = {
				label = "Hello",
				count = 1,
			},
			colorMode = "Dark",
		})
		if cleanup then
			cleanup()
		end

		local noCleanupFn = noCleanupStory.story :: (target: Instance, props: Flipbook.StoryProps) -> ()
		noCleanupFn(target, {
			container = container,
			controls = {},
		})

		expect(renderedSummary).toBe("Target:Container:HELLO:2:Dark")
		expect(target.Name).toBe("Mounted")

		local storyModule: Flipbook.StoryModule = Flipbook.storyGroup({
			stories = {
				noCleanupStory,
			},
		})
		expect((storyModule :: Flipbook.StoryGroup).stories).toEqual({ noCleanupStory })

		target:Destroy()
		container:Destroy()
	end)
end)

describe("Storyteller compatibility", function()
	test("hydrates every control type produced by Flipbook through Storyteller", function()
		local target = Instance.new("Folder")
		local explicitColor = Color3.fromRGB(10, 20, 30)
		local explicitDate = DateTime.fromUniversalTime(2025, 6, 15, 12, 30, 0)

		local schema: Flipbook.StoryControlsSchema = {
			bareText = "Click Me",
			bareFlag = true,
			bareCount = 3,
			flag = Flipbook.boolean(false),
			text = Flipbook.string("Hello"),
			count = Flipbook.number(4, {
				range = NumberRange.new(0, 10),
				step = 1,
			}),
			volume = Flipbook.slider(50, {
				range = NumberRange.new(0, 100),
				step = 5,
			}),
			rgbColor = Flipbook.color(explicitColor),
			hexColor = Flipbook.color("#ff6464"),
			dateObj = Flipbook.date(explicitDate),
			isoDate = Flipbook.date("2025-06-15T12:30:00Z"),
			instance = Flipbook.object(target),
			font = Flipbook.select({
				Enum.Font.BuilderSans,
				Enum.Font.BuilderSansBold,
			}, {
				default = Enum.Font.BuilderSansBold,
			}),
			fallbackSelect = Flipbook.select({ "First", "Second" }),
			alignment = Flipbook.radio({ "Left", "Center", "Right" }, {
				default = "Center",
			}),
			decorations = Flipbook.multiSelect({ "Shadow", "Outline", "Glow" }, {
				default = { "Shadow", "Glow" },
			}),
			tags = Flipbook.check({ "Icon", "Badge" }),
		}

		--[[
			Flipbook narrows each control's `type` field to its literal tag
			while Storyteller types `type` as the wider `ControlType` union, so
			Luau's invariant table typing requires a cast even though the tables
			match at runtime.
		]]
		local hydrated = Storyteller.hydrateControls(schema :: Storyteller.StoryControlsSchema, {})

		expect(hydrated).toEqual({
			bareText = "Click Me",
			bareFlag = true,
			bareCount = 3,
			flag = false,
			text = "Hello",
			count = 4,
			volume = 50,
			rgbColor = explicitColor,
			hexColor = Color3.fromHex("#ff6464"),
			dateObj = explicitDate,
			isoDate = explicitDate,
			instance = target,
			font = Enum.Font.BuilderSansBold,
			fallbackSelect = "First",
			alignment = "Center",
			decorations = { "Shadow", "Glow" },
			tags = {},
		})

		local overridden = Storyteller.hydrateControls(schema :: Storyteller.StoryControlsSchema, {
			count = 999,
			volume = -50,
			alignment = "Right",
			tags = { "Badge" },
		})

		expect(overridden.count).toBe(10)
		expect(overridden.volume).toBe(0)
		expect(overridden.alignment).toBe("Right")
		expect(overridden.tags).toEqual({ "Badge" })

		target:Destroy()
	end)
end)
