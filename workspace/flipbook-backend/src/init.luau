local BuildChannel = require("@root/BuildChannel")
local BuildTarget = require("@root/BuildTarget")
local createTelemetry = require("@root/createTelemetry")
local getBuildInfo = require("@root/getBuildInfo")
local getLocalUserId = require("@root/getLocalUserId")
local getLogConfig = require("@root/getLogConfig")
local postFeedbackAsync = require("@root/postFeedbackAsync")
local requestAsync = require("@root/requestAsync")
local types = require("@root/types")

export type BuildChannel = types.BuildChannel
export type BuildInfo = types.BuildInfo
export type BuildTarget = types.BuildTarget
export type CreateTelemetryOptions = types.CreateTelemetryOptions
export type HttpResponse = types.HttpResponse
export type LogCallbacks = types.LogCallbacks
export type LogConfig = types.LogConfig
export type PostFeedbackOptions = types.PostFeedbackOptions
export type RequestFn = types.RequestFn
export type RequestOptions = types.RequestOptions

return table.freeze({
	BuildChannel = BuildChannel,
	BuildTarget = BuildTarget,
	createTelemetry = createTelemetry,
	getBuildInfo = getBuildInfo,
	getLocalUserId = getLocalUserId,
	getLogConfig = getLogConfig,
	postFeedbackAsync = postFeedbackAsync,
	requestAsync = requestAsync,
})
