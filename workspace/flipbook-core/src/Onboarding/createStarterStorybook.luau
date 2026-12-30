local FlipbookStorage = require("@workspace/flipbook-storage/src")

local WorkflowMode = require("@root/Onboarding/WorkflowMode")
local buildStarterFiles = require("@root/Onboarding/buildStarterFiles")
local types = require("@root/Onboarding/types")

local tryGetService = FlipbookStorage.tryGetService

type CreateStarterStorybookResult = types.CreateStarterStorybookResult
type DetectedPackages = types.DetectedPackages
type UiFramework = types.UiFramework

export type Options = {
	parent: Instance,
	framework: UiFramework,
	storybookName: string?,
	folderName: string?,
	packages: DetectedPackages?,
}

local function findAvailableName(parent: Instance, baseName: string): string
	if parent:FindFirstChild(baseName) == nil then
		return baseName
	end

	local suffix = 2
	while parent:FindFirstChild(`{baseName}{suffix}`) ~= nil do
		suffix += 1
	end
	return `{baseName}{suffix}`
end

local function createStarterStorybook(options: Options): CreateStarterStorybookResult
	local baseFolderName = options.folderName or "StarterStorybook"
	local folderName = findAvailableName(options.parent, baseFolderName)
	local storybookName = options.storybookName or "Starter"

	local generated = buildStarterFiles({
		framework = options.framework,
		workflowMode = WorkflowMode.Studio,
		storybookName = storybookName,
		folderName = folderName,
		packages = options.packages,
	})

	local changeHistory = tryGetService("ChangeHistoryService")
	local recordingId: string? = nil
	if changeHistory ~= nil and changeHistory:IsA("ChangeHistoryService") then
		local ok, id = pcall(function()
			return changeHistory:TryBeginRecording("Create Flipbook Starter Storybook")
		end)
		if ok and typeof(id) == "string" then
			recordingId = id
		end
	end

	local ok, resultOrErr = pcall(function(): CreateStarterStorybookResult
		local folder = Instance.new("Folder")
		folder.Name = folderName

		local componentModule = Instance.new("ModuleScript")
		componentModule.Name = generated.componentFile.moduleName
		componentModule.Source = generated.componentFile.source
		componentModule.Parent = folder

		local storyModule = Instance.new("ModuleScript")
		storyModule.Name = generated.storyFile.moduleName
		storyModule.Source = generated.storyFile.source
		storyModule.Parent = folder

		local storybookModule = Instance.new("ModuleScript")
		storybookModule.Name = generated.storybookFile.moduleName
		storybookModule.Source = generated.storybookFile.source
		storybookModule.Parent = folder

		-- Parent last so Storyteller discovers the complete storybook and
		-- starter story together instead of partial modules.
		folder.Parent = options.parent

		return {
			folder = folder,
			storybookModule = storybookModule,
			componentModule = componentModule,
			storyModule = storyModule,
		}
	end)

	if recordingId ~= nil and changeHistory ~= nil and changeHistory:IsA("ChangeHistoryService") then
		pcall(function()
			changeHistory:FinishRecording(
				recordingId,
				if ok then Enum.FinishRecordingOperation.Commit else Enum.FinishRecordingOperation.Cancel
			)
		end)
	end

	if not ok then
		error(resultOrErr, 0)
	end

	return resultOrErr
end

return createStarterStorybook
