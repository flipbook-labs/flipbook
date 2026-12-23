# FlipbookStorage

FlipbookStorage provides JSON-backed plugin settings persistence, slash-delimited DataModel path helpers, and safe service lookup for Flipbook.

Built for the Flipbook workspace.

## Use

```luau
local FlipbookStorage = require("@workspace/flipbook-storage/src")

local settingsStore = FlipbookStorage.createPluginSettingsStore({
	storageKey = "FlipbookUserSettings",
	defaultValue = defaultSettings,
	validate = validateSettings,
	getPlugin = getPlugin,
})

local instancePath = FlipbookStorage.getInstancePath(storyModule)
local resolved = FlipbookStorage.getInstanceFromPath(instancePath)
```

## Exports

- `createPluginSettingsStore(options)`: creates a reactive Charm store that loads, migrates, validates, and saves JSON settings through `Pluginlike`.
- `getInstancePath(instance, pathSeparator)` and `getInstanceFromPath(path)`: serialize and resolve DataModel instances using `/` separators so `.story` and `.spec` names stay unambiguous.
- `getAncestors(instance)`: returns an instance's ancestor chain from nearest parent to root.
- `tryGetService(serviceName)`: looks up a Roblox service without throwing when it is unavailable in the current context.
