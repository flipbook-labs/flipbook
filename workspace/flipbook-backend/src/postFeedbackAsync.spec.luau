local JestGlobals = require("@pkg/JestGlobals")

local postFeedbackAsync = require("./postFeedbackAsync")
local types = require("@root/types")

local expect = JestGlobals.expect
local test = JestGlobals.test

type HttpResponse = types.HttpResponse
type RequestOptions = types.RequestOptions

local function createResponse(isSuccess: boolean): HttpResponse
	return {
		Success = isSuccess,
		StatusCode = if isSuccess then 200 else 500,
		StatusMessage = if isSuccess then "OK" else "Error",
		Headers = {},
		Body = "",
	}
end

test("returns true when the backend accepts the feedback", function()
	local capturedUrl: string?
	local capturedOptions: RequestOptions?

	local result = postFeedbackAsync("Title", "Body", {
		request = function(url, options)
			capturedUrl = url
			capturedOptions = options
			return createResponse(true)
		end,
	})

	expect(result).toBe(true)
	expect(capturedUrl).toMatch("/feedback$")
	assert(capturedOptions, "expected request options")
	expect(capturedOptions.method).toBe("POST")
	local body = capturedOptions.body :: { [string]: unknown }
	expect(body.title).toBe("Title")
	expect(body.body).toBe("Body")
end)

test("returns false when the backend rejects the feedback", function()
	local result = postFeedbackAsync("Title", "Body", {
		request = function()
			return createResponse(false)
		end,
	})

	expect(result).toBe(false)
end)

test("returns false when the request can't be sent", function()
	local result = postFeedbackAsync("Title", "Body", {
		request = function()
			return nil
		end,
	})

	expect(result).toBe(false)
end)
