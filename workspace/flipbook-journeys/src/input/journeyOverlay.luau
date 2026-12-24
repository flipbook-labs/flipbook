local OVERLAY_NAME = "__FlipbookVirtualCursor"
local OVERLAY_ZINDEX = 10000

type ResetHandler = (widget: GuiBase2d) -> ()

type OverlayRecord = {
	overlay: Frame,
	destroyingConnection: RBXScriptConnection,
}

local overlaysByWidget: { [GuiBase2d]: OverlayRecord } = {}
local resetHandlers: { ResetHandler } = {}

local function registerResetHandler(handler: ResetHandler)
	if not table.find(resetHandlers, handler) then
		table.insert(resetHandlers, handler)
	end
end

local function destroyOverlay(widget: GuiBase2d)
	for _, handler in resetHandlers do
		handler(widget)
	end

	local record = overlaysByWidget[widget]
	if record == nil then
		return
	end
	overlaysByWidget[widget] = nil
	record.destroyingConnection:Disconnect()
	record.overlay:Destroy()
end

local function getOrCreateOverlay(widget: GuiBase2d): Frame
	local existing = overlaysByWidget[widget]
	if existing and existing.overlay.Parent == widget then
		return existing.overlay
	end
	if existing then
		destroyOverlay(widget)
	end

	local overlay = Instance.new("Frame")
	overlay.Name = OVERLAY_NAME
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.ClipsDescendants = false
	overlay.Active = false
	overlay.Interactable = false
	overlay.Selectable = false
	overlay.ZIndex = OVERLAY_ZINDEX
	overlay.Visible = true
	overlay.Parent = widget

	local destroyingConnection = widget.Destroying:Connect(function()
		destroyOverlay(widget)
	end)

	overlaysByWidget[widget] = {
		overlay = overlay,
		destroyingConnection = destroyingConnection,
	}

	return overlay
end

return {
	OVERLAY_NAME = OVERLAY_NAME,
	getOrCreateOverlay = getOrCreateOverlay,
	destroyOverlay = destroyOverlay,
	registerResetHandler = registerResetHandler,
}
