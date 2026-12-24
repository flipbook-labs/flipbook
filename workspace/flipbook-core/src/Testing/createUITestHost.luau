local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local LAYOUT_TIMEOUT_SECONDS = 2
local TEST_WIDGET_NAME = "FlipbookTests"

export type UITestHost = {
	screenGui: GuiBase2d,
	container: Frame,
	root: ReactRoblox.RootType,
	render: (element: React.Node) -> (),
	settle: (frames: number?) -> (),
	click: (target: GuiObject) -> (),
	findButton: (label: string) -> GuiObject?,
	findText: (pattern: string) -> GuiObject?,
	hasText: (pattern: string) -> boolean,
	destroy: () -> (),
}

local function isPreviewMode(): boolean
	return _G.__FLIPBOOK_PREVIEW_MODE__ == true
end

local function waitFrames(count: number)
	for _ = 1, count do
		RunService.Heartbeat:Wait()
	end
end

local function isShown(instance: GuiObject): boolean
	local current: Instance? = instance
	while current and current:IsA("GuiObject") do
		if not current.Visible then
			return false
		end
		current = current.Parent
	end
	return true
end

local function waitForLayout(target: GuiObject)
	local elapsed = 0
	local lastPosition = target.AbsolutePosition
	local lastSize = target.AbsoluteSize

	while true do
		elapsed += RunService.Heartbeat:Wait()
		local isSized = target.AbsoluteSize.X > 0 and target.AbsoluteSize.Y > 0
		local isStill = target.AbsolutePosition == lastPosition and target.AbsoluteSize == lastSize
		if isSized and isStill then
			return
		end
		if elapsed > LAYOUT_TIMEOUT_SECONDS then
			error(`{target:GetFullName()} was not laid out within {LAYOUT_TIMEOUT_SECONDS} seconds`)
		end
		lastPosition = target.AbsolutePosition
		lastSize = target.AbsoluteSize
	end
end

local function findTestWidget(): DockWidgetPluginGui?
	local ok, pluginGuiService = pcall(game.GetService, game, "PluginGuiService")
	if not ok or not pluginGuiService then
		return nil
	end
	local existing = pluginGuiService:FindFirstChild(TEST_WIDGET_NAME)
	if existing and existing:IsA("DockWidgetPluginGui") then
		return existing
	end
	return nil
end

--[[
	Mounts a full-screen container inside a `LayerCollector` with a
	`ReactRoblox` root. Expects the journey runner's live Heartbeat scheduler
	(`_G.__ROACT_17_MOCK_SCHEDULER__ = false`) so `render`, `settle`, and
	`click` can wait on `RunService.Heartbeat`. When Studio's `FlipbookTests`
	widget exists in `PluginGuiService`, this mounts inside it; otherwise it
	creates a `ScreenGui` in `Players.LocalPlayer.PlayerGui`. Journeys can
	render React trees, inspect laid-out text and buttons, and click them
	through `UserInputService:CreateVirtualInput`.
]]
local function createUITestHost(): UITestHost
	local existingWidget = findTestWidget()
	local screenGui: LayerCollector
	local ownsScreenGui = false

	if existingWidget then
		screenGui = existingWidget
	else
		local localPlayer = assert(
			Players.LocalPlayer,
			"UITestHost requires a Studio test widget or a local player (run with `lute run test --emulated --journeys` or `--studio`)"
		)
		local playerGui = localPlayer:WaitForChild("PlayerGui")

		local created = Instance.new("ScreenGui")
		created.Name = "FlipbookSpecHost"
		created.IgnoreGuiInset = true
		created.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		created.Parent = playerGui
		screenGui = created
		ownsScreenGui = true
	end

	local elapsed = 0
	while screenGui.AbsoluteSize.X == 0 do
		elapsed += RunService.Heartbeat:Wait()
		if elapsed > LAYOUT_TIMEOUT_SECONDS then
			error(`{screenGui.Name} was not laid out within {LAYOUT_TIMEOUT_SECONDS} seconds`)
		end
	end

	local container = Instance.new("Frame")
	container.Name = "Container"
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundTransparency = 1
	container.Parent = screenGui

	if isPreviewMode() then
		local padding = Instance.new("UIPadding")
		padding.PaddingTop = UDim.new(0, 24)
		padding.PaddingBottom = UDim.new(0, 64)
		padding.PaddingLeft = UDim.new(0, 24)
		padding.PaddingRight = UDim.new(0, 24)
		padding.Parent = container
	end

	local root = ReactRoblox.createRoot(container)

	local function settle(frames: number?)
		waitFrames(frames or 3)
	end

	local function render(element: React.Node)
		root:render(element)
		settle(3)
		if isPreviewMode() then
			task.wait(0.35)
		end
	end

	local function click(target: GuiObject)
		waitForLayout(target)
		FlipbookJourneys.clickAsync(screenGui, target, {
			isFastForward = not isPreviewMode(),
		})
		waitFrames(2)
		if isPreviewMode() then
			task.wait(0.45)
		end
	end

	local function findText(pattern: string): GuiObject?
		for _, descendant in screenGui:GetDescendants() do
			if
				(descendant:IsA("TextLabel") or descendant:IsA("TextButton") or descendant:IsA("TextBox"))
				and isShown(descendant)
				and descendant.Text:find(pattern, 1, true)
			then
				return descendant
			end
		end
		return nil
	end

	local function findButton(label: string): GuiObject?
		for _, descendant in screenGui:GetDescendants() do
			if
				(descendant:IsA("TextLabel") or descendant:IsA("TextButton"))
				and isShown(descendant)
				and descendant.Text == label
			then
				local button = if descendant:IsA("GuiButton")
					then descendant
					else descendant:FindFirstAncestorWhichIsA("GuiButton")
				if button and isShown(button) then
					return button
				end
			end
		end
		return nil
	end

	local function hasText(pattern: string): boolean
		return findText(pattern) ~= nil
	end

	local function destroy()
		if isPreviewMode() then
			task.wait(0.25)
		end
		root:unmount()
		RunService.Heartbeat:Wait()
		container:Destroy()
		FlipbookJourneys.virtualCursor.reset(screenGui)
		if ownsScreenGui then
			screenGui:Destroy()
		end
	end

	return {
		screenGui = screenGui,
		container = container,
		root = root,
		render = render,
		settle = settle,
		click = click,
		findButton = findButton,
		findText = findText,
		hasText = hasText,
		destroy = destroy,
	}
end

return createUITestHost
