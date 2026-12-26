local FlipbookStorage = require("@workspace/flipbook-storage/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local Sift = require("@pkg/Sift")

local InstancePicker = require("@root/Common/InstancePicker")
local defaultSettings = require("@root/UserSettings/defaultSettings")
local nextLayoutOrder = require("@root/Common/nextLayoutOrder")
local trim = require("@root/Common/trim")

local ButtonVariant = Foundation.Enums.ButtonVariant
local IconName = Foundation.Enums.IconName
local InputSize = Foundation.Enums.InputSize
local e = React.createElement
local getInstanceFromPath = FlipbookStorage.getInstanceFromPath
local getInstancePath = FlipbookStorage.getInstancePath
local useCallback = React.useCallback
local useState = React.useState

type CustomDiscoveryPath = defaultSettings.CustomDiscoveryPath
type PathListValue = defaultSettings.PathListValue

local MAX_CONTENT_WIDTH = 520
local HIDDEN_ROW_TRANSPARENCY = 0.5

export type Props = {
	label: string,
	hint: string?,
	value: PathListValue,
	defaultPaths: { string },
	isDefault: boolean,
	onChanged: (value: PathListValue) -> (),
	resolvePath: ((path: string) -> Instance?)?,
}

local function normalizePath(rawPath: string): string
	local trimmed = trim(rawPath)
	local withoutEdges = trimmed:gsub("^/+", ""):gsub("/+$", "")
	return withoutEdges
end

local function findCustomPathIndex(customPaths: { CustomDiscoveryPath }, targetPath: string): number?
	for index, entry in customPaths do
		if entry.path == targetPath then
			return index
		end
	end
	return nil
end

local function PathListSetting(props: Props)
	local draftPath, setDraftPath = useState("")
	local resolvePath: (path: string) -> Instance? = if props.resolvePath
		then props.resolvePath
		else getInstanceFromPath

	local normalizedDraft = normalizePath(draftPath)
	local isDraftAlreadyEnabled = false
	if normalizedDraft ~= "" then
		if table.find(props.defaultPaths, normalizedDraft) ~= nil then
			isDraftAlreadyEnabled = table.find(props.value.disabledDefaults, normalizedDraft) == nil
		else
			local customIndex = findCustomPathIndex(props.value.customPaths, normalizedDraft)
			if customIndex ~= nil then
				isDraftAlreadyEnabled = props.value.customPaths[customIndex].enabled
			end
		end
	end
	local canAddDraft = normalizedDraft ~= "" and not isDraftAlreadyEnabled

	local toggleDefaultPath = useCallback(function(path: string)
		local isCurrentlyDisabled = table.find(props.value.disabledDefaults, path) ~= nil
		local nextDisabledDefaults = if isCurrentlyDisabled
			then Sift.List.removeValue(props.value.disabledDefaults, path)
			else Sift.List.append(props.value.disabledDefaults, path)

		props.onChanged({
			disabledDefaults = nextDisabledDefaults,
			customPaths = props.value.customPaths,
		})
	end, { props.value, props.onChanged } :: { unknown })

	local toggleCustomPath = useCallback(function(path: string)
		local nextCustomPaths = Sift.List.map(props.value.customPaths, function(entry: CustomDiscoveryPath)
			if entry.path == path then
				return {
					path = entry.path,
					enabled = not entry.enabled,
				}
			end
			return entry
		end)

		props.onChanged({
			disabledDefaults = props.value.disabledDefaults,
			customPaths = nextCustomPaths,
		})
	end, { props.value, props.onChanged } :: { unknown })

	local removeCustomPath = useCallback(function(path: string)
		local nextCustomPaths = Sift.List.filter(props.value.customPaths, function(entry: CustomDiscoveryPath)
			return entry.path ~= path
		end)

		props.onChanged({
			disabledDefaults = props.value.disabledDefaults,
			customPaths = nextCustomPaths,
		})
	end, { props.value, props.onChanged } :: { unknown })

	local addPath = useCallback(
		function(rawPath: string): boolean
			local normalized = normalizePath(rawPath)
			if normalized == "" then
				return false
			end

			if table.find(props.defaultPaths, normalized) ~= nil then
				if table.find(props.value.disabledDefaults, normalized) ~= nil then
					props.onChanged({
						disabledDefaults = Sift.List.removeValue(props.value.disabledDefaults, normalized),
						customPaths = props.value.customPaths,
					})
					return true
				end
				return false
			end

			local existingIndex = findCustomPathIndex(props.value.customPaths, normalized)
			if existingIndex ~= nil then
				if not props.value.customPaths[existingIndex].enabled then
					toggleCustomPath(normalized)
					return true
				end
				return false
			end

			props.onChanged({
				disabledDefaults = props.value.disabledDefaults,
				customPaths = Sift.List.append(props.value.customPaths, {
					path = normalized,
					enabled = true,
				}),
			})
			return true
		end,
		{
			props.defaultPaths,
			props.value,
			props.onChanged,
			toggleCustomPath,
		} :: { unknown }
	)

	local onAddDraft = useCallback(function()
		if addPath(draftPath) then
			setDraftPath("")
		end
	end, { addPath, draftPath } :: { unknown })

	local onInstancePicked = useCallback(function(instance: Instance?)
		if instance ~= nil then
			addPath(getInstancePath(instance))
		end
	end, { addPath } :: { unknown })

	local onReset = useCallback(function()
		props.onChanged({
			disabledDefaults = {},
			customPaths = {},
		})
	end, { props.onChanged } :: { unknown })

	local function renderPathRow(options: {
		layoutOrder: number,
		path: string,
		isEnabled: boolean,
		toggleTestId: string,
		onToggle: () -> (),
		removeTestId: string?,
		onRemove: (() -> ())?,
	}): React.Node
		local isFound = resolvePath(options.path) ~= nil
		local labelTag = if options.isEnabled
			then "size-full-0 auto-y shrink text-align-x-left text-truncate-end text-body-small content-default"
			else "size-full-0 auto-y shrink text-align-x-left text-truncate-end text-body-small content-muted"

		return e(Foundation.View, {
			LayoutOrder = options.layoutOrder,
			GroupTransparency = if options.isEnabled then nil else HIDDEN_ROW_TRANSPARENCY,
			tag = "size-full-0 auto-y row align-y-center gap-small flex-between bg-shift-100 radius-medium padding-x-small padding-y-xsmall",
		}, {
			PathLabel = e(Foundation.Text, {
				LayoutOrder = 1,
				tag = labelTag,
				Text = options.path,
			}),

			MissingBadge = if options.isEnabled and not isFound
				then e(Foundation.Text, {
					LayoutOrder = 2,
					tag = "auto-xy text-caption-small content-muted",
					Text = "Not found",
				})
				else nil,

			Actions = e(Foundation.View, {
				LayoutOrder = 3,
				tag = "auto-xy row align-y-center gap-xsmall",
			}, {
				ToggleButton = e(Foundation.IconButton, {
					LayoutOrder = 1,
					icon = if options.isEnabled then IconName.Eye else IconName.EyeSlash,
					size = InputSize.XSmall,
					testId = options.toggleTestId,
					onActivated = options.onToggle,
				}),

				RemoveButton = if options.onRemove
					then e(Foundation.IconButton, {
						LayoutOrder = 2,
						icon = IconName.X,
						size = InputSize.XSmall,
						testId = options.removeTestId,
						onActivated = options.onRemove,
					})
					else nil,
			}),
		})
	end

	local defaultRows: { [string]: React.Node } = {}
	for index, path in props.defaultPaths do
		local isEnabled = table.find(props.value.disabledDefaults, path) == nil
		defaultRows[`Default_{index}_{path}`] = renderPathRow({
			layoutOrder = index,
			path = path,
			isEnabled = isEnabled,
			toggleTestId = `toggle-default-path-{path}`,
			onToggle = function()
				toggleDefaultPath(path)
			end,
		})
	end

	local customRows: { [string]: React.Node } = {}
	for index, entry in props.value.customPaths do
		customRows[`Custom_{index}_{entry.path}`] = renderPathRow({
			layoutOrder = index,
			path = entry.path,
			isEnabled = entry.enabled,
			toggleTestId = `toggle-custom-path-{entry.path}`,
			onToggle = function()
				toggleCustomPath(entry.path)
			end,
			removeTestId = `remove-custom-path-{entry.path}`,
			onRemove = function()
				removeCustomPath(entry.path)
			end,
		})
	end

	return e(Foundation.View, {
		tag = "size-full-0 auto-y col gap-medium",
		sizeConstraint = {
			MaxSize = Vector2.new(MAX_CONTENT_WIDTH, math.huge),
		},
	}, {
		Header = e(Foundation.View, {
			LayoutOrder = nextLayoutOrder(),
			tag = "size-full-0 auto-y col gap-xsmall",
		}, {
			TitleRow = e(Foundation.View, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y row align-y-center gap-small flex-between",
			}, {
				Label = e(Foundation.Text, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y shrink text-align-x-left text-label-medium content-default",
					Text = props.label,
				}),

				ResetButton = if not props.isDefault
					then e(Foundation.Button, {
						LayoutOrder = 2,
						text = "Reset to defaults",
						size = InputSize.XSmall,
						variant = ButtonVariant.Utility,
						testId = "reset-discovery-paths",
						onActivated = onReset,
					})
					else nil,
			}),

			Hint = if props.hint
				then e(Foundation.Text, {
					LayoutOrder = 2,
					tag = "size-full-0 auto-y text-align-x-left text-wrap text-caption-medium content-muted",
					Text = props.hint,
				})
				else nil,
		}),

		DefaultsGroup = e(Foundation.View, {
			LayoutOrder = nextLayoutOrder(),
			tag = "size-full-0 auto-y col gap-xsmall",
		}, {
			Heading = e(Foundation.Text, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y text-align-x-left text-label-small content-muted",
				Text = "Defaults",
			}),

			List = e(Foundation.View, {
				LayoutOrder = 2,
				tag = "size-full-0 auto-y col gap-xsmall",
			}, defaultRows),
		}),

		CustomGroup = e(Foundation.View, {
			LayoutOrder = nextLayoutOrder(),
			tag = "size-full-0 auto-y col gap-small",
		}, {
			Heading = e(Foundation.Text, {
				LayoutOrder = nextLayoutOrder(),
				tag = "size-full-0 auto-y text-align-x-left text-label-small content-muted",
				Text = "Custom paths",
			}),

			List = if #props.value.customPaths > 0
				then e(Foundation.View, {
					LayoutOrder = nextLayoutOrder(),
					tag = "size-full-0 auto-y col gap-xsmall",
				}, customRows)
				else nil,

			AddByText = e(Foundation.View, {
				LayoutOrder = nextLayoutOrder(),
				tag = "size-full-0 auto-y row align-y-center gap-small",
			}, {
				InputWrapper = e(Foundation.View, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y shrink",
				}, {
					Input = e(Foundation.TextInput, {
						label = "",
						text = draftPath,
						placeholder = "Add path (e.g. ReplicatedStorage/UI or PluginDebugService)",
						size = InputSize.Small,
						width = UDim.new(1, 0),
						testId = "discovery-path-input",
						onChanged = setDraftPath,
						onReturnPressed = onAddDraft,
					}),
				}),

				AddButton = e(Foundation.Button, {
					LayoutOrder = 2,
					text = "Add",
					size = InputSize.Small,
					variant = ButtonVariant.Standard,
					isDisabled = not canAddDraft,
					testId = "add-discovery-path",
					onActivated = onAddDraft,
				}),
			}),

			AddFromExplorer = e(Foundation.View, {
				LayoutOrder = nextLayoutOrder(),
				tag = "size-full-0 auto-y col gap-xsmall",
			}, {
				PickerLabel = e(Foundation.Text, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y text-align-x-left text-caption-medium content-muted",
					Text = "Or pick an Instance from Explorer",
				}),

				Picker = e(InstancePicker, {
					LayoutOrder = 2,
					value = nil,
					onChanged = onInstancePicked,
				}),
			}),
		}),
	})
end

return PathListSetting
