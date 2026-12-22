local FlipbookBackend = require("@workspace/flipbook-backend/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

local nextLayoutOrder = require("@root/Common/nextLayoutOrder")

local buildInfo = FlipbookBackend.getBuildInfo()

local BUILD_INFO = {
	{ label = "Version", value = buildInfo.version },
	{ label = "Channel", value = buildInfo.channel },
	{ label = "Hash", value = buildInfo.hash },
	{ label = "Target", value = buildInfo.target },
}

export type Props = {
	layoutOrder: number?,
}

local function BuildInfo(props: Props)
	local children: { [string]: React.Node } = {}
	for _, info in BUILD_INFO do
		children[info.label] = React.createElement(Foundation.Text, {
			tag = "auto-xy text-body-medium content-muted",
			LayoutOrder = nextLayoutOrder(),
			Text = `{info.label}: {info.value}`,
		})
	end

	return React.createElement(Foundation.View, {
		tag = "auto-xy col gap-medium align-x-center",
		LayoutOrder = props.layoutOrder,
	}, children)
end

return BuildInfo
