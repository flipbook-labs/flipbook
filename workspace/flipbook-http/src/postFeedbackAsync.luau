local FlipbookRuntime = require("@workspace/flipbook-runtime/src")

local requestAsync = require("@root/requestAsync")
local types = require("@root/types")

local getBuildInfo = FlipbookRuntime.getBuildInfo
local getLocalUserId = FlipbookRuntime.getLocalUserId

type PostFeedbackOptions = types.PostFeedbackOptions
type RequestFn = types.RequestFn

--[[
	Sends feedback to the backend, which files it as a GitHub issue. Returns
	whether the backend accepted it. `requestAsync` returns nil when the request
	can't be sent at all, such as when HTTP requests are disabled, so that counts
	as a failure too.
]]
local function postFeedbackAsync(title: string, body: string, options: PostFeedbackOptions?): boolean
	local buildInfo = getBuildInfo()
	local sendRequest: RequestFn = if options and options.request then options.request else requestAsync
	local log = if options then options.log else nil

	local res = sendRequest(`{_G.BASE_URL}/feedback`, {
		method = "POST",
		body = {
			title = title,
			body = body,
			userId = tostring(getLocalUserId()),
			buildVersion = buildInfo.version,
			buildChannel = buildInfo.channel,
			buildHash = buildInfo.hash,
		},
		log = log,
	})

	return res ~= nil and res.Success
end

return postFeedbackAsync
