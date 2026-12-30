local GettingStartedChecklistStory = require("./GettingStartedChecklist.story")
local describeStoryJourneys = require("@workspace/test-runner/src/studio/describeStoryJourneys")

describeStoryJourneys("GettingStartedChecklist", GettingStartedChecklistStory)
