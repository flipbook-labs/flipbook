# Flipbook

Flipbook is the companion package for authoring Stories and Storybooks for the [Flipbook](https://github.com/flipbook-labs/flipbook) Roblox Studio plugin. It exports control constructors, Luau types, and story helpers with no runtime dependencies.

Documentation lives at [flipbook-labs.github.io/flipbook](https://flipbook-labs.github.io/flipbook/docs/).

## Install

With Wally:

```toml
[dependencies]
Flipbook = "flipbook-labs/flipbook@2.9.0"
```

With Lute, add this to `pkg.luau` and run `lute pkg install --vendor`:

```luau
flipbook = {
	rev = "v2.9.0",
	sourceKind = "github",
	source = "https://github.com/flipbook-labs/flipbook",
	target = "workspace/flipbook-api",
},
```

## Use

Define a Storybook with `Flipbook.storybook` and a Story with `Flipbook.story`:

```luau
local Flipbook = require("@pkg/Flipbook")

return Flipbook.story({
	summary = "A configurable button",
	controls = {
		label = Flipbook.string("Click Me"),
		size = Flipbook.slider(16, {
			range = NumberRange.new(8, 32),
			step = 1,
		}),
		weight = Flipbook.select({ "Light", "Regular", "Bold" }),
		isDisabled = Flipbook.boolean(false),
	},
	story = function(props)
		local button = Instance.new("TextButton")
		button.Text = props.controls.label
		button.TextSize = props.controls.size
		button.Size = UDim2.fromOffset(200, 40)
		return button
	end,
})
```

See the [Controls](https://flipbook-labs.github.io/flipbook/docs/usage/controls) and [Typechecking](https://flipbook-labs.github.io/flipbook/docs/usage/typechecking) guides for every control constructor and type.

## Contributing

See [CONTRIBUTING.md](../../CONTRIBUTING.md).

## License

MIT.
