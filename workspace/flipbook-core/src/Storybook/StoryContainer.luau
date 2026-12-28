local React = require("@pkg/React")
local Storyteller = require("@pkg/Storyteller")

local mountStory = Storyteller.mountStory
local useEffect = React.useEffect
local useRef = React.useRef

type ExtraStoryProps = Storyteller.ExtraStoryProps
type LoadedStory<T> = Storyteller.LoadedStory<T>
type MountedStory = Storyteller.MountedStory
type StoryControls = Storyteller.StoryControls

export type Props = {
	story: LoadedStory<unknown>,
	controls: StoryControls?,
	extraProps: ExtraStoryProps?,
	onError: ((message: string) -> ())?,
}

local function StoryContainer(props: Props): React.ReactNode
	local containerRef = useRef<<Frame?>>(nil)
	local mountedRef = useRef<<MountedStory?>>(nil)
	local latestControlsRef = useRef(props.controls)
	local latestExtraPropsRef = useRef(props.extraProps)
	local latestOnErrorRef = useRef(props.onError)
	local appliedControlsRef = useRef<<StoryControls?>>(nil)
	local appliedExtraPropsRef = useRef<<ExtraStoryProps?>>(nil)

	latestControlsRef.current = props.controls
	latestExtraPropsRef.current = props.extraProps
	latestOnErrorRef.current = props.onError

	useEffect(function()
		local container = containerRef.current
		if not container then
			return
		end

		local initialControls = latestControlsRef.current
		local initialExtraProps = latestExtraPropsRef.current
		local errMessage: string?
		local success = xpcall(function()
			mountedRef.current = mountStory(container, props.story, {
				controls = initialControls,
				extraProps = initialExtraProps,
			})
		end, function(err: unknown)
			errMessage = debug.traceback(tostring(err), 2)
		end)

		if success then
			appliedControlsRef.current = initialControls
			appliedExtraPropsRef.current = initialExtraProps
		elseif latestOnErrorRef.current then
			latestOnErrorRef.current(errMessage or "Unknown error")
		end

		return function()
			local currentMounted = mountedRef.current
			mountedRef.current = nil
			appliedControlsRef.current = nil
			appliedExtraPropsRef.current = nil

			if currentMounted then
				currentMounted.unmount()
			end
		end
	end, { props.story } :: { unknown })

	useEffect(function()
		local currentMounted = mountedRef.current
		if not currentMounted then
			return
		end
		if props.controls == appliedControlsRef.current and props.extraProps == appliedExtraPropsRef.current then
			return
		end

		local errMessage: string?
		local success = xpcall(function()
			currentMounted.update(props.controls, props.extraProps)
		end, function(err: unknown)
			errMessage = debug.traceback(tostring(err), 2)
		end)

		if success then
			appliedControlsRef.current = props.controls
			appliedExtraPropsRef.current = props.extraProps
		elseif latestOnErrorRef.current then
			latestOnErrorRef.current(errMessage or "Unknown error")
		end
	end, { props.controls, props.extraProps } :: { unknown })

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ref = containerRef,
	})
end

return StoryContainer
