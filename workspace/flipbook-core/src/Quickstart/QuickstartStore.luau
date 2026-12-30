local Charm = require("@pkg/Charm")

local createQuickstartStore = require("@root/Quickstart/createQuickstartStore")

return {
	get = Charm.computed(function()
		return createQuickstartStore()
	end),
}
