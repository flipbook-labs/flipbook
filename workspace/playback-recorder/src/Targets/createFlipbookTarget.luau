local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AppMode = require("@workspace/flipbook-core/src/Enums/AppMode")
local LocalStorageStore = require("@workspace/flipbook-core/src/Plugin/LocalStorageStore")
local MockPlugin = require("@workspace/flipbook-core/src/Testing/MockPlugin")
local Telemetry = require("@workspace/flipbook-telemetry/src")
local createFlipbookApp = require("@workspace/flipbook-core/src/createFlipbookApp")
local types = require("@root/types")

type ActionArgs = types.ActionArgs
type CustomActionDefinition = types.CustomActionDefinition
type MountedTarget = types.MountedTarget
type PlaybackTarget = types.PlaybackTarget

local STORY_TEMPLATE = [[
return {
	story = function(parent, _props)
		local label = Instance.new("TextLabel")
		label.Text = %q
		label.Size = UDim2.fromOffset(260, 44)
		label.BackgroundTransparency = 1
		label.TextSize = 20
		label.TextColor3 = Color3.fromRGB(235, 240, 248)
		label.Parent = parent
		return function()
			label:Destroy()
		end
	end,
}
]]

local function createFlipbookTarget(): PlaybackTarget
	return {
		id = "flipbook",
		name = "Flipbook App Shell",
		mount = function(container: Frame, overlayGui: GuiBase2d): MountedTarget
			local hostFrame = Instance.new("Frame")
			hostFrame.Name = "FlipbookHost"
			hostFrame.Size = UDim2.fromScale(1, 1)
			hostFrame.BackgroundTransparency = 1
			hostFrame.Parent = container

			local fixturesRoot = Instance.new("Folder")
			fixturesRoot.Name = "PlaybackRecorderFixtures"
			fixturesRoot.Parent = ReplicatedStorage

			local storybooksByName: { [string]: Folder } = {}
			local storiesByName: { [string]: ModuleScript } = {}
			local originalSources: { [ModuleScript]: string } = {}

			local telemetry = Telemetry.create({
				context = {
					buildChannel = "test",
					buildHash = "playback",
					buildVersion = "0.0.0",
				},
				readLegacyConsent = function()
					return Telemetry.ConsentState.Denied
				end,
				transport = function() end,
			})

			local mockPlugin = MockPlugin.new()
			-- Keep `rememberLastOpenedStory` off so a fresh mount does not
			-- double-activate the first Story selected in the sidebar (#721).
			mockPlugin:SetSetting(
				"FlipbookUserSettings",
				HttpService:JSONEncode({
					rememberLastOpenedStory = false,
					controlsHeight = 110,
				})
			)

			local app = createFlipbookApp(hostFrame, {
				plugin = mockPlugin,
				overlayGui = overlayGui,
				mode = AppMode.PluginWidget,
				telemetry = telemetry,
				trackLifecycleTelemetry = false,
			})

			app.mount()

			local actions: { CustomActionDefinition } = {
				{
					name = "updateStoryText",
					label = "Edit Story Source",
					description = "Replaces a Story module's source text in place to trigger Flipbook hot-reload.",
					defaultArgs = {
						storyName = "Functional.story",
						fromText = "Functional Story",
						toText = "Hot reloaded!",
					},
					run = function(args: ActionArgs)
						local storyName = `{args.storyName or "Functional.story"}`
						local fromText = `{args.fromText or "Functional Story"}`
						local toText = `{args.toText or "Hot reloaded!"}`

						local story = storiesByName[storyName]
						if not story then
							local inPlace = ReplicatedStorage:FindFirstChild(storyName, true)
							if inPlace and inPlace:IsA("ModuleScript") then
								story = inPlace
							end
						end
						if not story then
							error(`Could not find editable ModuleScript "{storyName}" in ReplicatedStorage`)
						end

						if not originalSources[story] then
							originalSources[story] = story.Source
						end

						local updated = story.Source:gsub(fromText, toText, 1)
						story.Source = updated
					end,
				},
				{
					name = "addStorybook",
					label = "Add Storybook",
					description = "Creates a Storybook folder with one Story in ReplicatedStorage.",
					defaultArgs = {
						name = "Synced Storybook",
						storyName = "Synced.story",
						text = "Hello from a sync",
					},
					run = function(args: ActionArgs)
						local name = `{args.name or "Synced Storybook"}`
						local storyName = `{args.storyName or "Synced.story"}`
						local text = `{args.text or "Hello from a sync"}`

						local folder = Instance.new("Folder")
						folder.Name = name

						local storybook = Instance.new("ModuleScript")
						storybook.Name = `{name}.storybook`
						storybook.Source =
							`return \{ name = {string.format("%q", name)}, storyRoots = \{ script.Parent \} \}`
						storybook.Parent = folder

						local story = Instance.new("ModuleScript")
						story.Name = storyName
						story.Source = STORY_TEMPLATE:format(text)
						story.Parent = folder

						folder.Parent = fixturesRoot
						storybooksByName[name] = folder
						storiesByName[storyName] = story
					end,
				},
				{
					name = "replaceStorySource",
					label = "Update Story Source",
					description = "Replaces a fixture Story's source text as a Rojo sync would.",
					defaultArgs = {
						storyName = "Synced.story",
						text = "Synced again!",
					},
					run = function(args: ActionArgs)
						local storyName = `{args.storyName or "Synced.story"}`
						local text = `{args.text or "Synced again!"}`
						local story = storiesByName[storyName]
						if not story then
							error(`No fixture story "{storyName}" found; add a Storybook first`)
						end
						story.Source = STORY_TEMPLATE:format(text)
					end,
				},
				{
					name = "removeStorybook",
					label = "Remove Storybook",
					description = "Destroys a fixture Storybook folder.",
					defaultArgs = {
						name = "Synced Storybook",
					},
					run = function(args: ActionArgs)
						local name = `{args.name or "Synced Storybook"}`
						local folder = storybooksByName[name]
						if folder then
							folder:Destroy()
							storybooksByName[name] = nil
						end
					end,
				},
			}

			local function destroy()
				for story, originalSource in originalSources do
					pcall(function()
						story.Source = originalSource
					end)
				end
				table.clear(originalSources)
				fixturesRoot:Destroy()
				pcall(function()
					local localStorageStore = LocalStorageStore.get()
					localStorageStore.setStorage({})
					app.destroy()
				end)
				hostFrame:Destroy()
			end

			return {
				destroy = destroy,
				actions = actions,
			}
		end,
	}
end

return createFlipbookTarget
