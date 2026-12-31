# Flipbook

Flipbook is the companion package for authoring Stories and Storybooks for the [Flipbook](https://github.com/flipbook-labs/flipbook) Roblox Studio plugin. It exports control constructors, Luau types, and story helpers with no runtime dependencies.

Documentation lives at [flipbook-labs.github.io/flipbook](https://flipbook-labs.github.io/flipbook/docs/).

## Install

### Wally

Add `Flipbook` to `wally.toml`:

```toml
[dependencies]
Flipbook = "flipbook-labs/flipbook@2.9.0"
```

After running `wally install`, require the package through your Wally packages alias, such as `@pkg/Flipbook` when `pkg` points at `./Packages`.

### Lute

Add `flipbook` to `pkg.luau` and run `lute pkg install --vendor`:

```luau
flipbook = {
	rev = "v2.9.0",
	sourceKind = "github",
	source = "https://github.com/flipbook-labs/flipbook",
	target = "workspace/flipbook-api",
},
```

Vendoring copies the package into `.lpm/` instead of creating `Packages/Flipbook.lua`, and its entry point lives at `src/init.luau`. Define an `lpm` alias in `.config.luau`:

```luau
return {
	luau = {
		aliases = {
			lpm = "./.lpm",
		},
	},
}
```

Then require the vendored package through `@lpm`:

```luau
local Flipbook = require("@lpm/flipbook@v2.9.0/src")

return Flipbook.story({
	summary = "A configurable button",
	controls = {
		label = Flipbook.string("Click Me"),
	},
	story = function(props)
		local button = Instance.new("TextButton")
		button.Text = props.controls.label
		button.Size = UDim2.fromOffset(200, 40)
		return button
	end,
})
```

## Use

Define a Storybook with `Flipbook.storybook` and a Story with `Flipbook.story`. With Wally and a `pkg` alias pointing at `./Packages`:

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

If you installed with Lute, replace the `require("@pkg/Flipbook")` line with the `@lpm` path shown under [Lute](#lute).

See the [Controls](https://flipbook-labs.github.io/flipbook/docs/usage/controls) and [Typechecking](https://flipbook-labs.github.io/flipbook/docs/usage/typechecking) guides for every control constructor and type.

## Contributing

See [CONTRIBUTING.md](../../CONTRIBUTING.md).

## License

MIT.
