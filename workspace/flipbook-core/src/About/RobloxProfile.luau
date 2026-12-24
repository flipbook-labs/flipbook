local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

local logger = require("@root/logger")
local nextLayoutOrder = require("@root/Common/nextLayoutOrder")

local useEffect = React.useEffect
local useRef = React.useRef
local useState = React.useState
local useTokens = Foundation.Hooks.useTokens

local FADE_IN_TWEEN = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

export type Props = {
	userId: number,
	LayoutOrder: number?,
	getUsernameAsync: ((userId: number) -> string)?,
}

local function RobloxProfile(props: Props)
	local tokens = useTokens()
	local usernameRef = useRef<<TextLabel?>>(nil)

	local username, setUsername = useState<<string?>>(nil)

	useEffect(function()
		local isCancelled = false
		setUsername(nil)

		task.spawn(function()
			local ok, resolvedUsername = pcall(function()
				if props.getUsernameAsync then
					return props.getUsernameAsync(props.userId)
				end
				return Players:GetNameFromUserIdAsync(props.userId)
			end)

			if isCancelled then
				return
			end

			if ok then
				setUsername(resolvedUsername)
			else
				logger:Warn(`Failed to look up username for userId {props.userId}: {resolvedUsername}`)
			end
		end)

		return function()
			isCancelled = true
		end
	end, { props.userId, props.getUsernameAsync } :: { unknown })

	useEffect(function(): (() -> ())?
		local label = usernameRef.current
		if not label then
			return nil
		end

		label.TextTransparency = 1
		if username == nil then
			return nil
		end

		local tween = TweenService:Create(label, FADE_IN_TWEEN, {
			TextTransparency = 0,
		})
		tween:Play()

		return function()
			tween:Cancel()
		end
	end, { username } :: { unknown })

	return React.createElement(Foundation.View, {
		tag = "auto-xy row align-y-center gap-xsmall",
		LayoutOrder = props.LayoutOrder,
	}, {
		Avatar = React.createElement(Foundation.Avatar, {
			userId = props.userId,
			backplateStyle = tokens.Color.Surface.Surface_300,
			LayoutOrder = nextLayoutOrder(),
		}),

		Username = React.createElement(Foundation.Text, {
			tag = "auto-xy text-label-medium",
			LayoutOrder = nextLayoutOrder(),
			Text = if username then `@{username}` else "",
			ref = usernameRef,
		}),
	})
end

return RobloxProfile
