local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local ReactRoblox = require("@pkg/ReactRoblox")

local act = ReactRoblox.act

local LAYOUT_TIMEOUT_SECONDS = 2

export type UiTestHost = {
	screenGui: GuiBase2d,
	container: Frame,
	root: ReactRoblox.RootType,
	click: (target: GuiObject) -> (),
	findButton: (label: string) -> GuiObject?,
	findText: (pattern: string) -> GuiObject?,
	hasText: (pattern: string) -> boolean,
	destroy: () -> (),
}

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
		elapsed += task.wait()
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

--[[
	Mounts a full-screen `ScreenGui` in the local player's `PlayerGui` with a
	`ReactRoblox` root inside it. Specs can render components into `root`,
	inspect laid-out text and buttons, and click them through
	`UserInputService:CreateVirtualInput`.
]]
local function createUiTestHost(): UiTestHost
	local localPlayer =
		assert(Players.LocalPlayer, "UiTestHost requires a local player (run with `lute run test --local`)")
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "FlipbookSpecHost"
	screenGui.IgnoreGuiInset = true
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	local container = Instance.new("Frame")
	container.Name = "Container"
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundTransparency = 1
	container.Parent = screenGui

	local root = ReactRoblox.createRoot(container)

	local function click(target: GuiObject)
		act(function()
			waitForLayout(target)

			local virtualInput = UserInputService:CreateVirtualInput(screenGui)
			local position = target.AbsolutePosition - screenGui.AbsolutePosition + target.AbsoluteSize / 2
			virtualInput:SendMousePosition(position)
			task.wait()
			virtualInput:SendMouseButton(position, Enum.UserInputType.MouseButton1, true)
			task.wait()
			virtualInput:SendMouseButton(position, Enum.UserInputType.MouseButton1, false)
			task.wait()
		end)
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
		act(function()
			root:unmount()
		end)
		screenGui:Destroy()
	end

	return {
		screenGui = screenGui,
		container = container,
		root = root,
		click = click,
		findButton = findButton,
		findText = findText,
		hasText = hasText,
		destroy = destroy,
	}
end

return createUiTestHost
