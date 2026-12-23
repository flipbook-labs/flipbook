local createTelemetry = require("@root/createTelemetry")
local postFeedbackAsync = require("@root/postFeedbackAsync")
local requestAsync = require("@root/requestAsync")
local types = require("@root/types")

export type CreateTelemetryOptions = types.CreateTelemetryOptions
export type HttpResponse = types.HttpResponse
export type LogCallbacks = types.LogCallbacks
export type PostFeedbackOptions = types.PostFeedbackOptions
export type RequestFn = types.RequestFn
export type RequestOptions = types.RequestOptions

return table.freeze({
	createTelemetry = createTelemetry,
	postFeedbackAsync = postFeedbackAsync,
	requestAsync = requestAsync,
})
