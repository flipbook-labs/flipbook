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
