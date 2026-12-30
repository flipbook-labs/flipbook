local FlipbookStorage = require("@workspace/flipbook-storage/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local Storyteller = require("@pkg/Storyteller")

local CodeBlock = require("@root/Common/CodeBlock")
local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local InstancePicker = require("@root/Common/InstancePicker")
local StarterFileKind = require("@root/Onboarding/StarterFileKind")
local UiFramework = require("@root/Onboarding/UiFramework")
local WorkflowMode = require("@root/Onboarding/WorkflowMode")
local buildStarterFiles = require("@root/Onboarding/buildStarterFiles")
local createStarterStorybook = require("@root/Onboarding/createStarterStorybook")
local detectFrameworkPackages = require("@root/Onboarding/detectFrameworkPackages")
local frameworks = require("@root/Onboarding/frameworks")
local types = require("@root/Onboarding/types")

local tryGetService = FlipbookStorage.tryGetService

local Badge = Foundation.Badge
local BadgeVariant = Foundation.Enums.BadgeVariant
local Button = Foundation.Button
local ButtonSize = Foundation.Enums.ButtonSize
local ButtonVariant = Foundation.Enums.ButtonVariant
local Divider = Foundation.Divider
local Icon = Foundation.Icon
local IconName = Foundation.Enums.IconName
local IconSize = Foundation.Enums.IconSize
local InputSize = Foundation.Enums.InputSize
local ScrollView = Foundation.ScrollView
local Text = Foundation.Text
local View = Foundation.View

local useTokens = Foundation.Hooks.useTokens

local e = React.createElement
local useCallback = React.useCallback
local useEffect = React.useEffect
local useMemo = React.useMemo
local useState = React.useState

type CreateStarterStorybookResult = types.CreateStarterStorybookResult
type DetectedPackages = types.DetectedPackages
type StarterFileKind = types.StarterFileKind
type UiFrameworkType = types.UiFramework
type WorkflowModeType = types.WorkflowMode

export type Props = {
	initialWorkflow: WorkflowModeType?,
	initialFramework: UiFrameworkType?,
	defaultDestination: Instance?,
	packageSearchRoots: { Instance }?,
	onStorybookCreated: ((result: CreateStarterStorybookResult, framework: UiFrameworkType) -> ())?,
}

local function getDefaultDestination(override: Instance?): Instance?
	if override ~= nil then
		return override
	end
	return tryGetService("ReplicatedStorage")
end

local function StarterOnboardingView(props: Props)
	local tokens = useTokens()
	local flipbookStore = FlipbookStoreContext.use()

	local workflowMode, setWorkflowMode = useState((props.initialWorkflow or WorkflowMode.Studio) :: WorkflowModeType)
	local framework, setFramework = useState((props.initialFramework or UiFramework.Plain) :: UiFrameworkType)
	local destination, setDestination = useState<<Instance?>>(function()
		return getDefaultDestination(props.defaultDestination)
	end)
	local packagesBySlot, setPackagesBySlot = useState<<DetectedPackages>>({})
	local activeFileKind, setActiveFileKind = useState(StarterFileKind.Storybook :: StarterFileKind)
	local isStudioPreviewOpen, setIsStudioPreviewOpen = useState(false)
	local creationProblem, setCreationProblem = useState<<string?>>(nil)

	useEffect(function()
		if props.initialWorkflow ~= nil then
			setWorkflowMode(props.initialWorkflow)
		end
	end, { props.initialWorkflow })

	useEffect(function()
		if props.initialFramework ~= nil then
			setFramework(props.initialFramework)
		end
	end, { props.initialFramework })

	useEffect(function()
		if props.defaultDestination ~= nil then
			setDestination(props.defaultDestination)
		end
	end, { props.defaultDestination })

	useEffect(function()
		local detected = detectFrameworkPackages(framework, props.packageSearchRoots)
		setPackagesBySlot(detected)
		setCreationProblem(nil)
	end, { framework, props.packageSearchRoots } :: { unknown })

	local frameworkDefinition = frameworks.get(framework)

	local starterFiles = useMemo(function()
		return buildStarterFiles({
			framework = framework,
			workflowMode = workflowMode,
			packages = packagesBySlot,
		})
	end, { framework, workflowMode, packagesBySlot } :: { unknown })

	local selectedFile = useMemo(function()
		for _, file in starterFiles.files do
			if file.kind == activeFileKind then
				return file
			end
		end
		return starterFiles.storybookFile
	end, { starterFiles, activeFileKind } :: { unknown })

	local missingPackageCount = useMemo(function(): number
		local missing = 0
		for _, slot in frameworkDefinition.packageSlots do
			if packagesBySlot[slot.key] == nil then
				missing += 1
			end
		end
		return missing
	end, { frameworkDefinition, packagesBySlot } :: { unknown })

	local onCreateStarter = useCallback(
		function()
			if destination == nil then
				setCreationProblem("Select a destination in Explorer before creating a starter storybook.")
				return
			end

			setCreationProblem(nil)

			local ok, resultOrErr = pcall(function()
				return createStarterStorybook({
					parent = destination,
					framework = framework,
					packages = packagesBySlot,
				})
			end)

			if not ok then
				setCreationProblem(tostring(resultOrErr))
				return
			end

			local result = resultOrErr :: CreateStarterStorybookResult
			if props.onStorybookCreated ~= nil then
				props.onStorybookCreated(result, framework)
				return
			end

			local loadedOk, loadedStorybook = pcall(Storyteller.loadStorybookModule, result.storybookModule)
			flipbookStore.openStory(result.storyModule, if loadedOk then loadedStorybook else nil)
		end,
		{
			destination,
			framework,
			packagesBySlot,
			props.onStorybookCreated,
			flipbookStore,
		} :: { unknown }
	)

	local frameworkButtons: { [string]: React.Node } = {}
	for index, definition in frameworks.list do
		local isSelected = definition.id == framework
		frameworkButtons[`Framework_{definition.id}`] = e(Button, {
			LayoutOrder = index,
			text = definition.displayName,
			size = ButtonSize.Small,
			variant = if isSelected then ButtonVariant.Emphasis else ButtonVariant.Standard,
			onActivated = function()
				setFramework(definition.id)
			end,
		})
	end

	local packageRows: { [string]: React.Node } = {}
	for index, slot in frameworkDefinition.packageSlots do
		local selectedModule = packagesBySlot[slot.key]
		packageRows[`Package_{slot.key}`] = e(View, {
			LayoutOrder = index,
			tag = "size-full-0 auto-y col gap-xsmall",
		}, {
			RowHeader = e(View, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y row align-y-center flex-x-between gap-small",
			}, {
				Label = e(Text, {
					LayoutOrder = 1,
					tag = "auto-xy text-title-small content-default",
					Text = slot.displayName,
				}),

				Status = e(Badge, {
					LayoutOrder = 2,
					text = if selectedModule ~= nil then "Ready" else slot.wallyHint,
					variant = if selectedModule ~= nil then BadgeVariant.Success else BadgeVariant.Neutral,
					size = InputSize.Small,
				}),
			}),

			Picker = e(InstancePicker, {
				LayoutOrder = 2,
				value = selectedModule :: Instance?,
				onChanged = function(nextInstance: Instance?)
					if nextInstance ~= nil and not nextInstance:IsA("ModuleScript") then
						setCreationProblem(
							`{slot.displayName} must be a ModuleScript (selected {nextInstance.ClassName}).`
						)
						return
					end
					setCreationProblem(nil)
					setPackagesBySlot(function(prev)
						local nextPackages = table.clone(prev)
						nextPackages[slot.key] = nextInstance :: ModuleScript?
						return nextPackages
					end)
				end,
			}),
		})
	end

	local fileTabs: { [string]: React.Node } = {}
	for index, file in starterFiles.files do
		fileTabs[`Tab_{file.kind}`] = e(Button, {
			LayoutOrder = index,
			text = file.fileName,
			size = ButtonSize.Small,
			variant = if file.kind == selectedFile.kind then ButtonVariant.Emphasis else ButtonVariant.Subtle,
			onActivated = function()
				setActiveFileKind(file.kind)
			end,
		})
	end

	return e(ScrollView, {
		tag = "size-full bg-surface-200",
		scroll = {
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.fromScale(0, 0),
			ScrollingDirection = Enum.ScrollingDirection.Y,
		},
		layout = {
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		},
	}, {
		Container = e(View, {
			tag = "size-full-0 auto-y col gap-large padding-xlarge",
			sizeConstraint = {
				MaxSize = Vector2.new(680, math.huge),
			},
		}, {
			Header = e(View, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y col gap-small align-x-left",
			}, {
				TitleRow = e(View, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y row align-y-center gap-medium",
				}, {
					Icon = e(Icon, {
						LayoutOrder = 1,
						name = IconName.SquareBooks,
						style = tokens.Color.ActionStandard.Foreground,
						size = IconSize.Medium,
					}),

					Title = e(Text, {
						LayoutOrder = 2,
						tag = "size-full-0 auto-y shrink text-align-x-left text-heading-medium content-emphasis text-wrap",
						Text = "Set up your first Storybook",
					}),
				}),

				Subtitle = e(Text, {
					LayoutOrder = 2,
					tag = "size-full-0 auto-y text-align-x-left text-body-medium content-muted text-wrap",
					Text = "No storybooks were found in this place. Pick your workflow and UI framework to get started.",
				}),
			}),

			WorkflowSection = e(View, {
				LayoutOrder = 2,
				tag = "size-full-0 auto-y col gap-small",
			}, {
				Label = e(Text, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y text-align-x-left text-title-small content-emphasis",
					Text = "1. Project workflow",
				}),

				Buttons = e(View, {
					LayoutOrder = 2,
					tag = "size-full-0 auto-y row gap-small",
				}, {
					Studio = e(Button, {
						LayoutOrder = 1,
						text = "Roblox Studio",
						size = ButtonSize.Small,
						variant = if workflowMode == WorkflowMode.Studio
							then ButtonVariant.Emphasis
							else ButtonVariant.Standard,
						onActivated = function()
							setWorkflowMode(WorkflowMode.Studio)
						end,
					}),

					Rojo = e(Button, {
						LayoutOrder = 2,
						text = "Rojo / Filesystem",
						size = ButtonSize.Small,
						variant = if workflowMode == WorkflowMode.Rojo
							then ButtonVariant.Emphasis
							else ButtonVariant.Standard,
						onActivated = function()
							setWorkflowMode(WorkflowMode.Rojo)
						end,
					}),
				}),
			}),

			FrameworkSection = e(View, {
				LayoutOrder = 3,
				tag = "size-full-0 auto-y col gap-small",
			}, {
				Label = e(Text, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y text-align-x-left text-title-small content-emphasis",
					Text = "2. UI framework",
				}),

				Buttons = e(View, {
					LayoutOrder = 2,
					tag = "size-full-0 auto-y row gap-small wrap",
				}, frameworkButtons),

				Summary = e(Text, {
					LayoutOrder = 3,
					tag = "size-full-0 auto-y text-align-x-left text-body-small content-muted text-wrap",
					Text = frameworkDefinition.summary,
				}),
			}),

			Divider = e(Divider, {
				LayoutOrder = 4,
			}),

			StudioWorkflow = if workflowMode == WorkflowMode.Studio
				then e(View, {
					LayoutOrder = 5,
					tag = "size-full-0 auto-y col gap-medium bg-surface-100 radius-medium padding-large",
				}, {
					DestinationGroup = e(View, {
						LayoutOrder = 1,
						tag = "size-full-0 auto-y col gap-xsmall",
					}, {
						Label = e(Text, {
							LayoutOrder = 1,
							tag = "size-full-0 auto-y text-align-x-left text-title-small content-emphasis",
							Text = "Destination folder",
						}),

						Hint = e(Text, {
							LayoutOrder = 2,
							tag = "size-full-0 auto-y text-align-x-left text-body-small content-muted text-wrap",
							Text = "Flipbook creates a StarterStorybook folder with a .storybook, component, and .story module.",
						}),

						Picker = e(InstancePicker, {
							LayoutOrder = 3,
							value = destination,
							onChanged = setDestination,
						}),
					}),

					PackagesGroup = if #frameworkDefinition.packageSlots > 0
						then e(View, {
							LayoutOrder = 2,
							tag = "size-full-0 auto-y col gap-small",
						}, {
							Header = e(Text, {
								LayoutOrder = 1,
								tag = "size-full-0 auto-y text-align-x-left text-title-small content-emphasis",
								Text = "Framework packages",
							}),

							Hint = e(Text, {
								LayoutOrder = 2,
								tag = "size-full-0 auto-y text-align-x-left text-body-small content-muted text-wrap",
								Text = if missingPackageCount == 0
									then "Detected your package modules automatically. You can override any selection below."
									else "Point Flipbook at your package modules in Explorer, or generate with placeholder require paths to update later.",
							}),

							Rows = e(View, {
								LayoutOrder = 3,
								tag = "size-full-0 auto-y col gap-small",
							}, packageRows),
						})
						else nil,

					ErrorText = if creationProblem ~= nil
						then e(Text, {
							LayoutOrder = 3,
							tag = "size-full-0 auto-y text-align-x-left text-body-small content-alert text-wrap",
							Text = creationProblem,
						})
						else nil,

					ActionsRow = e(View, {
						LayoutOrder = 4,
						tag = "size-full-0 auto-y row align-y-center flex-x-between gap-small",
					}, {
						CreateButton = e(Button, {
							LayoutOrder = 1,
							text = "Create Starter Storybook",
							variant = ButtonVariant.Emphasis,
							size = ButtonSize.Small,
							isDisabled = destination == nil,
							onActivated = onCreateStarter,
						}),

						TogglePreview = e(Button, {
							LayoutOrder = 2,
							text = if isStudioPreviewOpen then "Hide code preview" else "Preview generated code",
							variant = ButtonVariant.Subtle,
							size = ButtonSize.Small,
							onActivated = function()
								setIsStudioPreviewOpen(function(prev)
									return not prev
								end)
							end,
						}),
					}),

					CodePreview = if isStudioPreviewOpen
						then e(View, {
							LayoutOrder = 5,
							tag = "size-full-0 auto-y col gap-small",
						}, {
							Tabs = e(View, {
								LayoutOrder = 1,
								tag = "size-full-0 auto-y row gap-xsmall wrap",
							}, fileTabs),

							Code = e(CodeBlock, {
								layoutOrder = 2,
								source = selectedFile.source,
							}),
						})
						else nil,
				})
				else nil,

			RojoWorkflow = if workflowMode == WorkflowMode.Rojo
				then e(View, {
					LayoutOrder = 5,
					tag = "size-full-0 auto-y col gap-medium bg-surface-100 radius-medium padding-large",
				}, {
					Notice = e(Text, {
						LayoutOrder = 1,
						tag = "size-full-0 auto-y text-align-x-left text-body-small content-muted text-wrap",
						Text = "Rojo syncs files from disk, so Flipbook leaves your DataModel untouched. Add these files to your repository and sync with Rojo to preview your first story.",
					}),

					Tabs = e(View, {
						LayoutOrder = 2,
						tag = "size-full-0 auto-y row gap-xsmall wrap",
					}, fileTabs),

					FilePath = e(Text, {
						LayoutOrder = 3,
						tag = "size-full-0 auto-y text-align-x-left text-caption-medium content-muted",
						Text = selectedFile.pathHint,
					}),

					Code = e(CodeBlock, {
						layoutOrder = 4,
						source = selectedFile.source,
					}),

					PackageNote = if #frameworkDefinition.packageSlots > 0
						then e(Text, {
							LayoutOrder = 5,
							tag = "size-full-0 auto-y text-align-x-left text-caption-medium content-muted text-wrap",
							Text = `Make sure {frameworkDefinition.displayName} is installed in your Packages folder and synced to ReplicatedStorage.Packages (or update the require paths to match your project).`,
						})
						else nil,
				})
				else nil,
		}),
	})
end

return StarterOnboardingView
