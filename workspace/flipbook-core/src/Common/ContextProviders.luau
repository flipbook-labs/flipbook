local FlipbookAgents = require("@workspace/flipbook-agents/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local Storyteller = require("@pkg/Storyteller")

local AgentContext = require("@root/Agent/AgentContext")
local ContextStack = require("@root/Common/ContextStack")
local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local PluginStore = require("@root/Plugin/PluginStore")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local useColorMode = require("@root/Common/useColorMode")
local useDiscoveryRoots = require("@root/Storybook/useDiscoveryRoots")
local useThemeName = require("@root/Common/useThemeName")

local AppMode = FlipbookRuntime.AppMode
local useEffect = React.useEffect
local useMemo = React.useMemo
local useRef = React.useRef

type AppMode = FlipbookRuntime.AppMode
type AgentController = FlipbookAgents.AgentController
type FlipbookStore = createFlipbookStore.FlipbookStore
type Pluginlike = FlipbookRuntime.Pluginlike

export type Props = {
	plugin: Pluginlike,
	colorMode: Foundation.ColorMode?,
	themeName: Foundation.ThemeName?,
	overlayGui: GuiBase2d?,
	mode: AppMode?,
	store: FlipbookStore?,
	agentController: AgentController?,
	discoveryRoots: { Instance }?,
	children: React.Node?,
}

local function ContextProviders(props: Props)
	local colorMode: Foundation.ColorMode = useColorMode()
	local themeName: Foundation.ThemeName = useThemeName()
	local defaultDiscoveryRoots = useDiscoveryRoots()
	local discoveryRoots = props.discoveryRoots or defaultDiscoveryRoots
	local discoveryRootsRef = useRef(discoveryRoots)
	discoveryRootsRef.current = discoveryRoots
	local store = useMemo(function()
		return props.store
			or createFlipbookStore({
				mode = props.mode or AppMode.PluginWidget,
				plugin = props.plugin,
			})
	end, { props.mode, props.plugin, props.store } :: { unknown })

	useEffect(function()
		PluginStore.get().setPlugin(props.plugin)
	end, { props.plugin })

	useEffect(function()
		return Storyteller.startDiscovery(discoveryRootsRef.current)
	end, {})

	useEffect(function()
		Storyteller.setDiscoveryRoots(discoveryRoots)
	end, { discoveryRoots })

	return React.createElement(ContextStack, {
		providers = {
			React.createElement(AgentContext.Provider, {
				value = props.agentController,
			}),
			React.createElement(Foundation.FoundationProvider, {
				colorMode = props.colorMode or colorMode,
				themeName = props.themeName or themeName,
				overlayGui = props.overlayGui,
			}),
			React.createElement(FlipbookStoreContext.Provider, {
				store = store,
			}),
		},
	}, props.children)
end

return ContextProviders
