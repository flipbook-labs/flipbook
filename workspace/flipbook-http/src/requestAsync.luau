local HttpService = game:GetService("HttpService")

local Sift = require("@pkg/Sift")

local types = require("@root/types")

type HttpResponse = types.HttpResponse
type RequestOptions = types.RequestOptions

local function requestAsync(url: string, options: RequestOptions?): HttpResponse?
	local log = if options then options.log else nil
	local method = if options and options.method then options.method else "GET"
	local headers: { [string]: string | number | boolean } = if options and options.headers
		then Sift.Dictionary.copy(options.headers)
		else {}

	local body: string?
	if options and options.body ~= nil then
		if typeof(options.body) == "table" then
			headers["Content-Type"] = "application/json"
			body = HttpService:JSONEncode(options.body)
		else
			body = tostring(options.body)
		end
	end

	if log and log.debug then
		log.debug(`{method} {url}`)
	end

	local res: HttpResponse?
	local success, err = pcall(function()
		res = HttpService:RequestAsync({
			Url = url,
			Method = method,
			Headers = headers,
			Body = body,
		})
	end)

	if not success and log and log.warn then
		log.warn("failed to communicate with backend:", err)
	end
	if res and not res.Success and log and log.warn then
		log.warn("failed sending event to backend:", res.StatusMessage)
	end

	return res
end

return requestAsync
