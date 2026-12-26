local React = require("@pkg/React")

local useEffect = React.useEffect

-- Specs read and call props whose types differ for each component.
-- lute-lint-ignore(no_any)
type Props = { [string]: any }

export type FoundationStub = {
	components: { [string]: unknown },
	getMountedProps: (componentName: string) -> { Props },
}

--[[
	Specs run on a cloud server with no mouse, so they can't press Foundation's
	buttons or checkboxes. Foundation's Dialog errors there too, because its
	animation connects to RenderStepped. A spec can mock Foundation with
	`components` instead.

	Each stubbed component renders only its children. `getMountedProps` returns
	the props of every mounted copy of a component, so a spec can read them and
	call their callbacks. Its argument is the component's name, such as
	"Checkbox" or "Dialog.Root".

	`components` only has the parts of Foundation that the components under test
	use.
]]
local function createFoundationStub(): FoundationStub
	local mountedProps: { [string]: { Props } } = {}

	local function getMountedProps(componentName: string): { Props }
		return mountedProps[componentName] or {}
	end

	local function createComponent(componentName: string)
		return function(props: Props): React.Node
			useEffect(function()
				local mounted = getMountedProps(componentName)
				mountedProps[componentName] = mounted
				table.insert(mounted, props)

				return function()
					local index = table.find(mounted, props)
					if index then
						table.remove(mounted, index)
					end
				end
			end, { props })

			return React.createElement(React.Fragment, nil, props.children)
		end
	end

	local function makeEnumProxy()
		return setmetatable({}, {
			__index = function(_self, name: string)
				return name
			end,
		})
	end

	local stubTokens = {
		Color = {
			ActionAlert = {
				Foreground = { Color3 = Color3.new(1, 0, 0), Transparency = 0 },
			},
			Content = {
				Default = { Color3 = Color3.new(1, 1, 1), Transparency = 0 },
				Muted = { Color3 = Color3.new(0.7, 0.7, 0.7), Transparency = 0 },
			},
		},
		Typography = {
			BodySmall = { FontSize = 12, Font = Enum.Font.BuilderSans },
			BodyMedium = { FontSize = 14, Font = Enum.Font.BuilderSans },
		},
	}

	return {
		components = {
			Alert = createComponent("Alert"),
			Button = createComponent("Button"),
			Checkbox = createComponent("Checkbox"),
			Dialog = {
				Actions = createComponent("Dialog.Actions"),
				Content = createComponent("Dialog.Content"),
				Root = createComponent("Dialog.Root"),
				Text = createComponent("Dialog.Text"),
				Title = createComponent("Dialog.Title"),
			},
			Divider = createComponent("Divider"),
			Dropdown = {
				Root = createComponent("Dropdown.Root"),
			},
			Enums = {
				AlertSeverity = makeEnumProxy(),
				AlertVariant = makeEnumProxy(),
				ButtonSize = makeEnumProxy(),
				ButtonVariant = makeEnumProxy(),
				DividerOrientation = makeEnumProxy(),
				IconName = makeEnumProxy(),
				IconSize = makeEnumProxy(),
				InputSize = makeEnumProxy(),
				ControlState = makeEnumProxy(),
				StateLayerAffordance = makeEnumProxy(),
				-- Flipbook's default settings read names from this enum when they
				-- load. Each value in Foundation's enum is its own name.
				ThemeName = makeEnumProxy(),
			},
			FoundationProvider = createComponent("FoundationProvider"),
			Hooks = {
				useOverlay = function()
					return nil
				end,
				useTokens = function()
					return stubTokens
				end,
			},
			Icon = createComponent("Icon"),
			IconButton = createComponent("IconButton"),
			ScrollView = createComponent("ScrollView"),
			Text = createComponent("Text"),
			TextInput = createComponent("TextInput"),
			Utility = {
				withCommonProps = function(_props: Props, base: Props)
					return base
				end,
			},
			View = createComponent("View"),
		},
		getMountedProps = getMountedProps,
	}
end

return createFoundationStub
