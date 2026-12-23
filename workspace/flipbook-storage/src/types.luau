local FlipbookRuntime = require("@workspace/flipbook-runtime/src")

type Pluginlike = FlipbookRuntime.Pluginlike

export type Getter<T> = () -> T
export type Update<T> = ((prev: T) -> T) | T
export type Setter<T> = (update: Update<T>) -> T

export type LogCallbacks = {
	debug: ((message: string) -> ())?,
	info: ((message: string, detail: unknown?) -> ())?,
	warn: ((message: string, detail: unknown?) -> ())?,
}

export type PluginSettingsStoreOptions<T> = {
	storageKey: string,
	defaultValue: T,
	validate: (value: unknown) -> (boolean, string),
	getPlugin: () -> Pluginlike?,
	migrate: ((saved: { [string]: unknown }) -> { [string]: unknown })?,
	log: LogCallbacks?,
}

export type PluginSettingsStore<T> = {
	getStorage: Getter<T>,
	setStorage: Setter<T>,

	isSettingDefault: (settingName: string) -> boolean,

	getIsLoading: Getter<boolean>,
	getErr: Getter<string?>,

	waitForLoaded: () -> (),
}

return nil
