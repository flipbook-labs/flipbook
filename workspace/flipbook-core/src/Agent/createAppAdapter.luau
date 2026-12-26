local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FlipbookAgents = require("@workspace/flipbook-agents/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local FlipbookStorage = require("@workspace/flipbook-storage/src")
local Storyteller = require("@pkg/Storyteller")

local FLIPBOOK_RUNTIME_TAG = FlipbookRuntime.FLIPBOOK_RUNTIME_TAG
local getInstanceFromPath = FlipbookStorage.getInstanceFromPath
local getInstancePath = FlipbookStorage.getInstancePath

type AppAdapter = FlipbookAgents.AppAdapter
type StorybookInfo = FlipbookAgents.StorybookInfo
type StoryInfo = FlipbookAgents.StoryInfo
type LoadedStorybook = Storyteller.LoadedStorybook
type UnavailableStorybook = Storyteller.UnavailableStorybook

type Storybooks = {
	available: { LoadedStorybook },
	unavailable: { UnavailableStorybook },
}

export type Dependencies = {
	embedFlipbook: (destination: Instance) -> Instance,
	getStorybooks: () -> Storybooks,
	getOrphanedStoryModules: (() -> { ModuleScript })?,
	getCurrentStory: () -> (ModuleScript?, LoadedStorybook?),
	openStory: (storyModule: ModuleScript, storybook: LoadedStorybook?) -> (),
}

local function serializeStory(story: ModuleScript, storybook: LoadedStorybook?): StoryInfo
	local name = story.Name:gsub("%.story$", "")
	return {
		name = name,
		path = getInstancePath(story),
		storybook = if storybook then getInstancePath(storybook.source) else nil,
	}
end

local function resolveModuleScript(path: string, label: string): ModuleScript
	local instance = getInstanceFromPath(path)
	if instance == nil then
		error(`{label} not found at path: {path}`)
	end
	if not instance:IsA("ModuleScript") then
		error(`{label} must be a ModuleScript: {path}`)
	end
	return instance
end

local function createAppAdapter(dependencies: Dependencies): AppAdapter
	local function isDiscoveredStory(story: ModuleScript, storybook: LoadedStorybook): boolean
		return table.find(Storyteller.findStoryModulesForStorybook(storybook), story) ~= nil
	end

	local function findStorybook(storybookPath: string): LoadedStorybook
		for _, storybook in dependencies.getStorybooks().available do
			if getInstancePath(storybook.source) == storybookPath then
				return storybook
			end
		end
		error(`storybook is unavailable: {storybookPath}`)
	end

	local function findStorybookForStory(story: ModuleScript): LoadedStorybook?
		for _, storybook in dependencies.getStorybooks().available do
			if isDiscoveredStory(story, storybook) then
				return storybook
			end
		end
		return nil
	end

	return {
		embedFlipbook = function(parentPath: string?, overwrite: boolean)
			local destination = if parentPath then getInstanceFromPath(parentPath) else ReplicatedStorage
			if destination == nil then
				error(`embedFlipbook parent not found: {parentPath}`)
			end

			local existing = CollectionService:GetTagged(FLIPBOOK_RUNTIME_TAG)
			if #existing > 0 and not overwrite then
				error(
					`Flipbook runtime already exists at {getInstancePath(existing[1])}; pass overwrite = true to replace it`
				)
			end

			return getInstancePath(dependencies.embedFlipbook(destination))
		end,

		listStorybooks = function()
			local result: { StorybookInfo } = {}
			for _, storybook in dependencies.getStorybooks().available do
				table.insert(result, {
					name = storybook.name,
					path = getInstancePath(storybook.source),
				})
			end
			return result
		end,

		listStories = function(storybookPath: string?)
			local result = {}
			if storybookPath == nil then
				local orphans: { ModuleScript } = if dependencies.getOrphanedStoryModules
					then dependencies.getOrphanedStoryModules()
					else Storyteller.findOrphanedStoryModules(game, dependencies.getStorybooks().available)
				for _, story in orphans do
					table.insert(result, serializeStory(story, nil))
				end
			else
				local storybook = findStorybook(storybookPath)
				for _, story in Storyteller.findStoryModulesForStorybook(storybook) do
					table.insert(result, serializeStory(story, storybook))
				end
			end
			return result
		end,

		openStory = function(storyPath: string, storybookPath: string?)
			local story = resolveModuleScript(storyPath, "story")
			local storybook = if storybookPath then findStorybook(storybookPath) else findStorybookForStory(story)
			if storybook ~= nil and not isDiscoveredStory(story, storybook) then
				error(`story is not discovered by storybook {storybookPath}: {storyPath}`)
			end
			if storybook == nil and not Storyteller.isStoryModule(story) then
				error(`story must be a discovered .story ModuleScript: {storyPath}`)
			end
			dependencies.openStory(story, storybook)
			return serializeStory(story, storybook)
		end,

		getCurrentStory = function()
			local story, storybook = dependencies.getCurrentStory()
			return if story then serializeStory(story, storybook) else nil
		end,
	}
end

return createAppAdapter
