export type ControlType =
	"Boolean"
	| "Number"
	| "String"
	| "Check"
	| "Color"
	| "Date"
	| "MultiSelect"
	| "Object"
	| "Radio"
	| "Select"
	| "Slider"

local ControlType = table.freeze({
	Boolean = "Boolean" :: "Boolean",
	Number = "Number" :: "Number",
	String = "String" :: "String",
	Check = "Check" :: "Check",
	Color = "Color" :: "Color",
	Date = "Date" :: "Date",
	MultiSelect = "MultiSelect" :: "MultiSelect",
	Object = "Object" :: "Object",
	Radio = "Radio" :: "Radio",
	Select = "Select" :: "Select",
	Slider = "Slider" :: "Slider",
})

return ControlType
