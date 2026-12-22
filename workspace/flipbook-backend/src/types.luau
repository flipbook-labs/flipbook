local BuildChannel = require("@root/BuildChannel")
local BuildTarget = require("@root/BuildTarget")

export type BuildChannel = BuildChannel.BuildChannel
export type BuildTarget = BuildTarget.BuildTarget

export type BuildInfo = {
	version: string,
	channel: string,
	hash: string,
	target: string,
}

export type LogConfig = {
	logLevel: string?,
	isOutputLoggingEnabled: boolean,
}

export type LogCallbacks = {
	debug: ((message: string) -> ())?,
	info: ((message: string, detail: unknown?) -> ())?,
	warn: ((message: string, detail: unknown?) -> ())?,
}

export type HttpResponse = {
	Success: boolean,
	StatusCode: number,
	StatusMessage: string,
	Headers: { [string]: string },
	Body: string,
}

export type RequestOptions = {
	method: string?,
	headers: { [string]: string | number | boolean }?,
	body: unknown?,
	log: LogCallbacks?,
}

export type RequestFn = (url: string, options: RequestOptions?) -> HttpResponse?

export type PostFeedbackOptions = {
	log: LogCallbacks?,
	request: RequestFn?,
}

export type CreateTelemetryOptions = {
	log: LogCallbacks?,
	request: RequestFn?,
}

return nil
