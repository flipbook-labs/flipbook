local StarterFileKind = require("@root/Onboarding/StarterFileKind")
local UiFramework = require("@root/Onboarding/UiFramework")
local WorkflowMode = require("@root/Onboarding/WorkflowMode")

export type StarterFileKind = StarterFileKind.StarterFileKind
export type UiFramework = UiFramework.UiFramework
export type WorkflowMode = WorkflowMode.WorkflowMode

export type FrameworkPackageSlot = {
	key: string,
	displayName: string,
	wallyHint: string,
	aliases: { string },
}

export type FrameworkDefinition = {
	id: UiFramework,
	displayName: string,
	summary: string,
	packageSlots: { FrameworkPackageSlot },
}

export type DetectedPackages = {
	[string]: ModuleScript?,
}

export type StarterFile = {
	kind: StarterFileKind,
	moduleName: string,
	fileName: string,
	pathHint: string,
	source: string,
}

export type StarterFilesResult = {
	storybookFile: StarterFile,
	componentFile: StarterFile,
	storyFile: StarterFile,
	files: { StarterFile },
}

export type CreateStarterStorybookResult = {
	folder: Folder,
	storybookModule: ModuleScript,
	componentModule: ModuleScript,
	storyModule: ModuleScript,
}

return nil
