local TelemetryConsentBannerStory = require("./TelemetryConsentBanner.story")
local describeStoryJourneys = require("@workspace/test-runner/src/studio/describeStoryJourneys")

describeStoryJourneys("TelemetryConsentBanner", TelemetryConsentBannerStory)
