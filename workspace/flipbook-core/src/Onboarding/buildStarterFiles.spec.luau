local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require("@pkg/JestGlobals")

local UiFramework = require("./UiFramework")
local WorkflowMode = require("./WorkflowMode")
local buildStarterFiles = require("./buildStarterFiles")
local frameworks = require("./frameworks")
local types = require("./types")

local expect = JestGlobals.expect
local test = JestGlobals.test

local WORKFLOW_MODES: { types.WorkflowMode } = {
	WorkflowMode.Studio,
	WorkflowMode.Rojo,
}

for _, definition in frameworks.list do
	for _, workflowMode: types.WorkflowMode in WORKFLOW_MODES do
		test(`generates storybook, component, and story files for {definition.id} in {workflowMode} mode`, function()
			local generated = buildStarterFiles({
				framework = definition.id,
				workflowMode = workflowMode,
			})

			expect(#generated.files).toBe(3)
			expect(generated.storybookFile.moduleName).toBe("Starter.storybook")
			expect(generated.storybookFile.source).toContain('name = "Starter"')
			expect(generated.storybookFile.source).toContain("script.Parent")
			expect(generated.storyFile.source).toContain("controls =")
			expect(generated.componentFile.source).never.toBe("")

			for _, slot in definition.packageSlots do
				expect(generated.storybookFile.source).toContain(`{slot.key} = {slot.key}`)
			end
		end)
	end
end

test("wires selected Studio package modules directly into generated requires", function()
	local tempFolder = Instance.new("Folder")
	tempFolder.Name = "StarterFilesTestPackages"
	tempFolder.Parent = ReplicatedStorage

	local reactModule = Instance.new("ModuleScript")
	reactModule.Name = "React"
	reactModule.Parent = tempFolder

	local reactRobloxModule = Instance.new("ModuleScript")
	reactRobloxModule.Name = "ReactRoblox"
	reactRobloxModule.Parent = tempFolder

	local packages: types.DetectedPackages = {
		React = reactModule,
		ReactRoblox = reactRobloxModule,
	}

	local generated = buildStarterFiles({
		framework = UiFramework.React,
		workflowMode = WorkflowMode.Studio,
		packages = packages,
	})

	expect(generated.storybookFile.source).toContain(
		'local React = require(game:GetService("ReplicatedStorage").StarterFilesTestPackages.React)'
	)
	expect(generated.storybookFile.source).toContain(
		'local ReactRoblox = require(game:GetService("ReplicatedStorage").StarterFilesTestPackages.ReactRoblox)'
	)
	expect(generated.componentFile.source).toContain(
		'local React = require(game:GetService("ReplicatedStorage").StarterFilesTestPackages.React)'
	)
	expect(generated.storybookFile.source).never.toContain("Replace this path")

	tempFolder:Destroy()
end)

test("includes placeholder guidance when Studio framework packages are not selected", function()
	local generated = buildStarterFiles({
		framework = UiFramework.Vide,
		workflowMode = WorkflowMode.Studio,
		packages = {},
	})

	expect(generated.storybookFile.source).toContain("Replace this path with your Vide ModuleScript (centau/vide)")
	expect(generated.componentFile.source).toContain("Vide.create")
end)
