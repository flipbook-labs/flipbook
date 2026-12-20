local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ScriptEditorService = game:GetService("ScriptEditorService")

local ReactRoblox = require("@pkg/ReactRoblox")

local inputTiming = require("@workspace/test-runner/src/studio/inputTiming")

local act = ReactRoblox.act

export type JourneyFixtures = {
	--- Adds a Folder holding a Storybook module named `name`, whose Stories
	--- are the folder's other modules. Returns the folder.
	addStorybook: (name: string) -> Folder,
	--- Adds a ModuleScript with this source, as a Rojo sync would.
	addModule: (parent: Instance, name: string, source: string) -> ModuleScript,
	--- Replaces a module's whole source at once, as a Rojo sync would.
	replaceSource: (module: ModuleScript, source: string) -> (),
	--- Types `text` into a module's source one character at a time, through
	--- the script editor, right after the first match of `after`.
	typeIntoSource: (module: ModuleScript, after: string, text: string) -> (),
	destroy: () -> (),
}

--[[
	Creates and changes Storybooks and Stories in the open place while a
	journey runs, the two ways people author them: a Rojo sync that adds
	and replaces whole modules, and someone typing in the script editor.
	Journeys remove a module by destroying it. Everything lives in one folder in ReplicatedStorage, which
	`destroy` removes.

	Each change runs inside `act`, since the app reacts to it by rendering.
]]
local function createJourneyFixtures(): JourneyFixtures
	local root = Instance.new("Folder")
	root.Name = "FlipbookJourneyFixtures"
	root.Parent = ReplicatedStorage

	local function addModule(parent: Instance, name: string, source: string): ModuleScript
		local module = Instance.new("ModuleScript")
		module.Name = name
		module.Source = source
		act(function()
			module.Parent = parent
		end)
		return module
	end

	local function addStorybook(name: string): Folder
		local folder = Instance.new("Folder")
		folder.Name = name
		addModule(folder, `{name}.storybook`, `return \{ name = "{name}", storyRoots = \{ script.Parent \} \}`)
		act(function()
			folder.Parent = root
		end)
		return folder
	end

	local function replaceSource(module: ModuleScript, source: string)
		act(function()
			module.Source = source
		end)
	end

	local function typeIntoSource(module: ModuleScript, after: string, text: string)
		local _, anchorEnd = module.Source:find(after, 1, true)
		if not anchorEnd then
			error(`{module:GetFullName()} has no "{after}" to type after`)
		end

		local cursor = anchorEnd
		for _, codepoint in utf8.codes(text) do
			local character = utf8.char(codepoint)
			act(function()
				ScriptEditorService:UpdateSourceAsync(module, function(source)
					return source:sub(1, cursor) .. character .. source:sub(cursor + 1, -1)
				end)
				task.wait(inputTiming.key)
			end)
			cursor += #character
		end
	end

	local function destroy()
		act(function()
			root:Destroy()
		end)
	end

	return {
		addStorybook = addStorybook,
		addModule = addModule,
		replaceSource = replaceSource,
		typeIntoSource = typeIntoSource,
		destroy = destroy,
	}
end

return createJourneyFixtures
