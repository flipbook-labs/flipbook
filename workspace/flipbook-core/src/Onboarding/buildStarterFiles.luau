local StarterFileKind = require("@root/Onboarding/StarterFileKind")
local UiFramework = require("@root/Onboarding/UiFramework")
local WorkflowMode = require("@root/Onboarding/WorkflowMode")
local buildModuleRequireExpression = require("@root/Onboarding/buildModuleRequireExpression")
local frameworks = require("@root/Onboarding/frameworks")
local types = require("@root/Onboarding/types")

type DetectedPackages = types.DetectedPackages
type StarterFile = types.StarterFile
type StarterFilesResult = types.StarterFilesResult
type UiFrameworkType = types.UiFramework
type WorkflowModeType = types.WorkflowMode

export type Options = {
	framework: UiFrameworkType,
	workflowMode: WorkflowModeType,
	storybookName: string?,
	folderName: string?,
	packages: DetectedPackages?,
}

local function buildPackageRequireLines(
	framework: UiFrameworkType,
	workflowMode: WorkflowModeType,
	packages: DetectedPackages?
): ({ string }, { string })
	local definition = frameworks.get(framework)
	local requireLines: { string } = {}
	local packageEntries: { string } = {}

	for _, slot in definition.packageSlots do
		local moduleScript = if packages then packages[slot.key] else nil

		if workflowMode == WorkflowMode.Studio then
			if moduleScript ~= nil then
				table.insert(requireLines, `local {slot.key} = require({buildModuleRequireExpression(moduleScript)})`)
			else
				table.insert(
					requireLines,
					`-- Replace this path with your {slot.displayName} ModuleScript ({slot.wallyHint})`
				)
				table.insert(
					requireLines,
					`local {slot.key} = require(game:GetService("ReplicatedStorage").Packages.{slot.key})`
				)
			end
		else
			table.insert(
				requireLines,
				`local {slot.key} = require(game:GetService("ReplicatedStorage").Packages.{slot.key})`
			)
		end

		table.insert(packageEntries, `\t\t{slot.key} = {slot.key},`)
	end

	return requireLines, packageEntries
end

local function buildStorybookSource(
	storybookName: string,
	framework: UiFrameworkType,
	workflowMode: WorkflowModeType,
	packages: DetectedPackages?
): string
	local requireLines, packageEntries = buildPackageRequireLines(framework, workflowMode, packages)
	local lines: { string } = {}

	if #requireLines > 0 then
		for _, line in requireLines do
			table.insert(lines, line)
		end
		table.insert(lines, "")
	end

	table.insert(lines, "return {")
	table.insert(lines, `\tname = {string.format("%q", storybookName)},`)
	table.insert(lines, "\tstoryRoots = {")
	table.insert(lines, "\t\tscript.Parent,")
	table.insert(lines, "\t},")

	if #packageEntries > 0 then
		table.insert(lines, "\tpackages = {")
		for _, entry in packageEntries do
			table.insert(lines, entry)
		end
		table.insert(lines, "\t},")
	end

	table.insert(lines, "}")

	return table.concat(lines, "\n")
end

local function getSinglePackageRequire(
	slotKey: string,
	workflowMode: WorkflowModeType,
	packages: DetectedPackages?
): string
	local moduleScript = if packages then packages[slotKey] else nil
	if workflowMode == WorkflowMode.Studio and moduleScript ~= nil then
		return `local {slotKey} = require({buildModuleRequireExpression(moduleScript)})`
	end
	return `local {slotKey} = require(game:GetService("ReplicatedStorage").Packages.{slotKey})`
end

local function buildPlainFiles(folderName: string): (string, string, string)
	local componentName = "StarterButton"

	local componentSource = [[export type Props = {
	label: string,
	isDisabled: boolean,
	onActivated: (() -> ())?,
}

local function StarterButton(props: Props): TextButton
	local button = Instance.new("TextButton")
	button.Name = "StarterButton"
	button.Text = if props.isDisabled then `{props.label} (Disabled)` else props.label
	button.TextSize = 16
	button.Font = Enum.Font.BuilderSansBold
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.BackgroundColor3 = if props.isDisabled
		then Color3.fromRGB(110, 114, 128)
		else Color3.fromRGB(58, 130, 246)
	button.AutoButtonColor = not props.isDisabled
	button.BorderSizePixel = 0
	button.Size = UDim2.fromOffset(220, 44)

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = button

	button.Activated:Connect(function()
		if not props.isDisabled and props.onActivated then
			props.onActivated()
		end
	end)

	return button
end

return StarterButton]]

	local storySource = [[local StarterButton = require(script.Parent.StarterButton)

local controls = {
	label = "Click me",
	isDisabled = false,
}

type Props = {
	controls: typeof(controls),
}

return {
	summary = "A plain Roblox button wired to live Flipbook controls.",
	controls = controls,
	story = function(props: Props)
		return StarterButton({
			label = props.controls.label,
			isDisabled = props.controls.isDisabled,
			onActivated = function()
				print("StarterButton clicked")
			end,
		})
	end,
}]]

	local _ = folderName
	return componentName, componentSource, storySource
end

local function buildReactFiles(workflowMode: WorkflowModeType, packages: DetectedPackages?): (string, string, string)
	local componentName = "StarterButton"
	local reactRequire = getSinglePackageRequire("React", workflowMode, packages)

	local componentSource = `{reactRequire}\n\n`
		.. [[export type Props = {
	label: string,
	isDisabled: boolean,
	onActivated: (() -> ())?,
}

local function StarterButton(props: Props)
	return React.createElement("TextButton", {
		Text = if props.isDisabled then `{props.label} (Disabled)` else props.label,
		TextSize = 16,
		Font = Enum.Font.BuilderSansBold,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundColor3 = if props.isDisabled
			then Color3.fromRGB(110, 114, 128)
			else Color3.fromRGB(58, 130, 246),
		AutoButtonColor = not props.isDisabled,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(220, 44),
		[React.Event.Activated] = function()
			if not props.isDisabled and props.onActivated then
				props.onActivated()
			end
		end,
	}, {
		Corner = React.createElement("UICorner", {
			CornerRadius = UDim.new(0, 8),
		}),
	})
end

return StarterButton]]

	local storySource = `{reactRequire}\n\n`
		.. [[local StarterButton = require(script.Parent.StarterButton)

local controls = {
	label = "Click me",
	isDisabled = false,
}

type Props = {
	controls: typeof(controls),
}

return {
	summary = "A React button driven by Flipbook controls.",
	controls = controls,
	story = function(props: Props)
		return React.createElement(StarterButton, {
			label = props.controls.label,
			isDisabled = props.controls.isDisabled,
			onActivated = function()
				print("StarterButton clicked")
			end,
		})
	end,
}]]

	return componentName, componentSource, storySource
end

local function buildFusionFiles(workflowMode: WorkflowModeType, packages: DetectedPackages?): (string, string, string)
	local componentName = "StarterButton"
	local fusionRequire = getSinglePackageRequire("Fusion", workflowMode, packages)

	local componentSource = `{fusionRequire}\n\n`
		.. [[local New = Fusion.New
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent

export type Props = {
	label: unknown,
	onActivated: (() -> ())?,
}

local function StarterButton(props: Props)
	return New("TextButton")({
		Text = props.label,
		TextSize = 16,
		Font = Enum.Font.BuilderSansBold,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundColor3 = Color3.fromRGB(58, 130, 246),
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(220, 44),
		[OnEvent("Activated")] = function()
			if props.onActivated then
				props.onActivated()
			end
		end,
		[Children] = {
			New("UICorner")({
				CornerRadius = UDim.new(0, 8),
			}),
		},
	})
end

return StarterButton]]

	local storySource = [[local StarterButton = require(script.Parent.StarterButton)

return {
	summary = "A Fusion button driven by reactive Flipbook controls.",
	controls = {
		label = "Click me",
	},
	story = function(props)
		return StarterButton({
			label = props.controls.label,
			onActivated = function()
				print("StarterButton clicked")
			end,
		})
	end,
}]]

	return componentName, componentSource, storySource
end

local function buildVideFiles(workflowMode: WorkflowModeType, packages: DetectedPackages?): (string, string, string)
	local componentName = "StarterButton"
	local videRequire = getSinglePackageRequire("Vide", workflowMode, packages)

	local componentSource = `{videRequire}\n\n`
		.. [[local create = Vide.create

export type Props = {
	label: () -> string,
	isDisabled: () -> boolean,
	onActivated: (() -> ())?,
}

local function StarterButton(props: Props)
	return create("TextButton")({
		Text = function()
			return if props.isDisabled() then `{props.label()} (Disabled)` else props.label()
		end,
		TextSize = 16,
		Font = Enum.Font.BuilderSansBold,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundColor3 = function()
			return if props.isDisabled()
				then Color3.fromRGB(110, 114, 128)
				else Color3.fromRGB(58, 130, 246)
		end,
		AutoButtonColor = function()
			return not props.isDisabled()
		end,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(220, 44),
		Activated = function()
			if not props.isDisabled() and props.onActivated then
				props.onActivated()
			end
		end,
		create("UICorner")({
			CornerRadius = UDim.new(0, 8),
		}),
	})
end

return StarterButton]]

	local storySource = [[local StarterButton = require(script.Parent.StarterButton)

return {
	summary = "A Vide button backed by reactive Storyteller sources.",
	controls = {
		label = "Click me",
		isDisabled = false,
	},
	story = function(props)
		return StarterButton({
			label = props.controls.label,
			isDisabled = props.controls.isDisabled,
			onActivated = function()
				print("StarterButton clicked")
			end,
		})
	end,
}]]

	return componentName, componentSource, storySource
end

local function buildRoactFiles(workflowMode: WorkflowModeType, packages: DetectedPackages?): (string, string, string)
	local componentName = "StarterButton"
	local roactRequire = getSinglePackageRequire("Roact", workflowMode, packages)

	local componentSource = `{roactRequire}\n\n`
		.. [[export type Props = {
	label: string,
	isDisabled: boolean,
	onActivated: (() -> ())?,
}

local function StarterButton(props: Props)
	return Roact.createElement("TextButton", {
		Text = if props.isDisabled then `{props.label} (Disabled)` else props.label,
		TextSize = 16,
		Font = Enum.Font.BuilderSansBold,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundColor3 = if props.isDisabled
			then Color3.fromRGB(110, 114, 128)
			else Color3.fromRGB(58, 130, 246),
		AutoButtonColor = not props.isDisabled,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(220, 44),
		[Roact.Event.Activated] = function()
			if not props.isDisabled and props.onActivated then
				props.onActivated()
			end
		end,
	}, {
		Corner = Roact.createElement("UICorner", {
			CornerRadius = UDim.new(0, 8),
		}),
	})
end

return StarterButton]]

	local storySource = `{roactRequire}\n\n`
		.. [[local StarterButton = require(script.Parent.StarterButton)

local controls = {
	label = "Click me",
	isDisabled = false,
}

type Props = {
	controls: typeof(controls),
}

return {
	summary = "A Roact button driven by Flipbook controls.",
	controls = controls,
	story = function(props: Props)
		return Roact.createElement(StarterButton, {
			label = props.controls.label,
			isDisabled = props.controls.isDisabled,
			onActivated = function()
				print("StarterButton clicked")
			end,
		})
	end,
}]]

	return componentName, componentSource, storySource
end

local function buildIrisFiles(workflowMode: WorkflowModeType, packages: DetectedPackages?): (string, string, string)
	local componentName = "StarterPanel"
	local irisRequire = getSinglePackageRequire("Iris", workflowMode, packages)

	local componentSource = `{irisRequire}\n\n`
		.. [[export type Props = {
	title: string,
	greeting: string,
}

local function StarterPanel(props: Props)
	Iris.Window({ props.title })
	Iris.Text({ props.greeting })
	if Iris.Button({ "Log greeting" }).clicked() then
		print(props.greeting)
	end
	Iris.End()
end

return StarterPanel]]

	local storySource = [[local StarterPanel = require(script.Parent.StarterPanel)

local controls = {
	title = "Starter Panel",
	greeting = "Hello from Flipbook!",
}

type Props = {
	controls: typeof(controls),
}

return {
	summary = "An immediate-mode Iris window driven by Flipbook controls.",
	controls = controls,
	story = function(props: Props)
		StarterPanel({
			title = props.controls.title,
			greeting = props.controls.greeting,
		})
	end,
}]]

	return componentName, componentSource, storySource
end

local function buildStarterFiles(options: Options): StarterFilesResult
	local storybookName = options.storybookName or "Starter"
	local folderName = options.folderName or "StarterStorybook"

	local componentName: string
	local componentSource: string
	local storySource: string

	if options.framework == UiFramework.Plain then
		componentName, componentSource, storySource = buildPlainFiles(folderName)
	elseif options.framework == UiFramework.React then
		componentName, componentSource, storySource = buildReactFiles(options.workflowMode, options.packages)
	elseif options.framework == UiFramework.Fusion then
		componentName, componentSource, storySource = buildFusionFiles(options.workflowMode, options.packages)
	elseif options.framework == UiFramework.Vide then
		componentName, componentSource, storySource = buildVideFiles(options.workflowMode, options.packages)
	elseif options.framework == UiFramework.Roact then
		componentName, componentSource, storySource = buildRoactFiles(options.workflowMode, options.packages)
	else
		componentName, componentSource, storySource = buildIrisFiles(options.workflowMode, options.packages)
	end

	local storybookSource =
		buildStorybookSource(storybookName, options.framework, options.workflowMode, options.packages)

	local storybookFile: StarterFile = {
		kind = StarterFileKind.Storybook,
		moduleName = `{storybookName}.storybook`,
		fileName = `{storybookName}.storybook.luau`,
		pathHint = `src/{folderName}/{storybookName}.storybook.luau`,
		source = storybookSource,
	}

	local componentFile: StarterFile = {
		kind = StarterFileKind.Component,
		moduleName = componentName,
		fileName = `{componentName}.luau`,
		pathHint = `src/{folderName}/{componentName}.luau`,
		source = componentSource,
	}

	local storyFile: StarterFile = {
		kind = StarterFileKind.Story,
		moduleName = `{componentName}.story`,
		fileName = `{componentName}.story.luau`,
		pathHint = `src/{folderName}/{componentName}.story.luau`,
		source = storySource,
	}

	return {
		storybookFile = storybookFile,
		componentFile = componentFile,
		storyFile = storyFile,
		files = {
			storybookFile,
			componentFile,
			storyFile,
		},
	}
end

return buildStarterFiles
