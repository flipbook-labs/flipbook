local QuickstartStory = require("./Quickstart.story")
local describeStoryJourneys = require("@workspace/test-runner/src/studio/describeStoryJourneys")

describeStoryJourneys("Quickstart", QuickstartStory)
