local React = require("@pkg/React")

local useCallback = React.useCallback
local useLayoutEffect = React.useLayoutEffect
local useRef = React.useRef

export type NativeGuiProps = {
	InputSink: Enum.InputSink?,
	Interactable: boolean?,
}

local function applyNativeGuiProps(instance: GuiObject, nativeProps: NativeGuiProps)
	if nativeProps.Interactable ~= nil then
		instance.Interactable = nativeProps.Interactable
	end

	if nativeProps.InputSink ~= nil then
		pcall(function()
			instance.InputSink = nativeProps.InputSink
		end)
	end
end

local function useNativeGuiProps(
	nativeProps: NativeGuiProps,
	forwardedRef: ((instance: GuiObject?) -> ())?
): (instance: GuiObject?) -> ()
	local guiObjectRef = useRef<<GuiObject?>>(nil)
	local propsRef = useRef(nativeProps)
	propsRef.current = nativeProps

	useLayoutEffect(function()
		local instance = guiObjectRef.current
		if instance then
			applyNativeGuiProps(instance, nativeProps)
		end
	end, { nativeProps.InputSink, nativeProps.Interactable } :: { unknown })

	return useCallback(function(instance: GuiObject?)
		guiObjectRef.current = instance
		if instance then
			applyNativeGuiProps(instance, propsRef.current)
		end
		if forwardedRef then
			forwardedRef(instance)
		end
	end, { forwardedRef } :: { unknown })
end

return useNativeGuiProps
