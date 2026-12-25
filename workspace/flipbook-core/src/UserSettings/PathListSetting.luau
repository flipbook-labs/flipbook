local FlipbookStorage = require("@workspace/flipbook-storage/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local Sift = require("@pkg/Sift")

local InstancePicker = require("@root/Common/InstancePicker")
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

local MAX_CONTENT_WIDTH = 520

export type Props = {
	label: string,
	hint: string?,
	paths: { string },
	defaultPaths: { string },
	isDefault: boolean,
	onChanged: (paths: { string }) -> (),
	resolvePath: ((path: string) -> Instance?)?,
}

local function normalizePath(rawPath: string): string
	local trimmed = trim(rawPath)
	local withoutEdges = trimmed:gsub("^/+", ""):gsub("/+$", "")
	return withoutEdges
end

local function PathListSetting(props: Props)
	local draftPath, setDraftPath = useState("")
	local resolvePath: (path: string) -> Instance? = if props.resolvePath
		then props.resolvePath
		else getInstanceFromPath

	local normalizedDraft = normalizePath(draftPath)
	local canAddDraft = normalizedDraft ~= "" and table.find(props.paths, normalizedDraft) == nil

	local addPath = useCallback(function(rawPath: string): boolean
		local normalized = normalizePath(rawPath)
		if normalized == "" or table.find(props.paths, normalized) ~= nil then
			return false
		end

		props.onChanged(Sift.List.append(props.paths, normalized))
		return true
	end, { props.paths, props.onChanged } :: { unknown })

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
		props.onChanged(table.clone(props.defaultPaths))
	end, { props.defaultPaths, props.onChanged } :: { unknown })

	local pathRows: { [string]: React.Node } = {}
	for index, path in props.paths do
		local isFound = resolvePath(path) ~= nil
		pathRows[`Path_{index}_{path}`] = e(Foundation.View, {
			LayoutOrder = index,
			tag = "size-full-0 auto-y row align-y-center gap-small flex-between bg-shift-100 radius-medium padding-x-small padding-y-xsmall",
		}, {
			PathLabel = e(Foundation.Text, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y shrink text-align-x-left text-truncate-end text-body-small content-default",
				Text = path,
			}),

			MissingBadge = if not isFound
				then e(Foundation.Text, {
					LayoutOrder = 2,
					tag = "auto-xy text-caption-small content-muted",
					Text = "Not found",
				})
				else nil,

			RemoveButton = e(Foundation.IconButton, {
				LayoutOrder = 3,
				icon = IconName.X,
				size = InputSize.XSmall,
				testId = `remove-path-{path}`,
				onActivated = function()
					props.onChanged(Sift.List.removeValue(props.paths, path))
				end,
			}),
		})
	end

	return e(Foundation.View, {
		tag = "size-full-0 auto-y col gap-small",
		sizeConstraint = {
			MaxSize = Vector2.new(MAX_CONTENT_WIDTH, math.huge),
		},
	}, {
		Header = e(Foundation.View, {
			LayoutOrder = nextLayoutOrder(),
			tag = "size-full-0 auto-y col gap-xsmall",
		}, {
			Label = e(Foundation.Text, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y text-align-x-left text-label-medium content-default",
				Text = props.label,
			}),

			Hint = if props.hint
				then e(Foundation.Text, {
					LayoutOrder = 2,
					tag = "size-full-0 auto-y text-align-x-left text-wrap text-caption-medium content-muted",
					Text = props.hint,
				})
				else nil,
		}),

		PathsList = if #props.paths > 0
			then e(Foundation.View, {
				LayoutOrder = nextLayoutOrder(),
				tag = "size-full-0 auto-y col gap-xsmall",
			}, pathRows)
			else e(Foundation.Text, {
				LayoutOrder = nextLayoutOrder(),
				tag = "size-full-0 auto-y text-align-x-left text-caption-medium content-muted padding-y-xsmall",
				Text = "No discovery paths configured.",
			}),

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

		Footer = if not props.isDefault
			then e(Foundation.View, {
				LayoutOrder = nextLayoutOrder(),
				tag = "size-full-0 auto-y row align-y-center",
			}, {
				ResetButton = e(Foundation.Button, {
					text = "Reset to defaults",
					size = InputSize.Small,
					variant = ButtonVariant.Utility,
					testId = "reset-discovery-paths",
					onActivated = onReset,
				}),
			})
			else nil,
	})
end

return PathListSetting
