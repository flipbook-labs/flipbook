local changeControl = require("@root/Journeys/changeControl")
local counterDemo = require("@root/Journeys/counterDemo")
local openStory = require("@root/Journeys/openStory")
local searchSidebar = require("@root/Journeys/searchSidebar")
local types = require("@root/types")

type Journey = types.Journey

local journeys: { Journey } = {
	openStory,
	changeControl,
	searchSidebar,
	counterDemo,
}

return journeys
