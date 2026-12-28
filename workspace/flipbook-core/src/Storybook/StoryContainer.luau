local React = require("@pkg/React")
local Storyteller = require("@pkg/Storyteller")

local mountStory = Storyteller.mountStory
local useEffect = React.useEffect
local useRef = React.useRef

type ExtraStoryProps = Storyteller.ExtraStoryProps
type LoadedStory<T> = Storyteller.LoadedStory<T>
type MountedStory = Storyteller.MountedStory
type StoryControls = Storyteller.StoryControls

type MountedSession = {
	story: LoadedStory<unknown>,
	mounted: MountedStory,
	controls: StoryControls?,
	extraProps: ExtraStoryProps?,
}

export type Props = {
	story: LoadedStory<unknown>,
	controls: StoryControls?,
	extraProps: ExtraStoryProps?,
	onError: ((message: string) -> ())?,
}

local function StoryContainer(props: Props): React.ReactNode
	local containerRef = useRef<<Frame?>>(nil)
	local sessionRef = useRef<<MountedSession?>>(nil)

	useEffect(function()
		return function()
			if sessionRef.current then
				sessionRef.current.mounted.unmount()
				sessionRef.current = nil
			end
		end
	end, {})

	useEffect(
		function()
			local container = containerRef.current
			if not container then
				return
			end

			local session = sessionRef.current
			local errMessage: string?

			if session and session.story == props.story then
				if session.controls == props.controls and session.extraProps == props.extraProps then
					return
				end

				local success = xpcall(function()
					session.mounted.update(props.controls, props.extraProps)
				end, function(err: unknown)
					errMessage = debug.traceback(tostring(err), 2)
				end)

				if success then
					session.controls = props.controls
					session.extraProps = props.extraProps
				elseif props.onError then
					props.onError(errMessage or "Unknown error")
				end
				return
			end

			if session then
				session.mounted.unmount()
				sessionRef.current = nil
			end

			local mounted: MountedStory?
			local success = xpcall(function()
				mounted = mountStory(container, props.story, {
					controls = props.controls,
					extraProps = props.extraProps,
				})
			end, function(err: unknown)
				errMessage = debug.traceback(tostring(err), 2)
			end)

			if success and mounted then
				sessionRef.current = {
					story = props.story,
					mounted = mounted,
					controls = props.controls,
					extraProps = props.extraProps,
				}
			elseif props.onError then
				props.onError(errMessage or "Unknown error")
			end
		end,
		{
			props.story,
			props.controls,
			props.extraProps,
			props.onError,
		} :: { unknown }
	)

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ref = containerRef,
	})
end

return StoryContainer
