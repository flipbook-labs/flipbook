---
aliases: [Frameworks]
---

# Frameworks

Flipbook has native support for the popular Roblox UI libraries, so you can write
stories no matter how you build your UI.

- [React](./react.md)
- [Fusion](./fusion.md)
- [Roact](./roact.md)

## Default and Typed Variants

Each framework page shows its Storybook and Story in two forms:

- **Default**: a plain table. The quickest way to write a Story.
- **Typed**: the same module wrapped with `Flipbook.storybook` and `Flipbook.story` from the [Flipbook companion package](../typechecking.md#installing-the-flipbook-package). Wrapping gives you static typechecking on your Storybooks and Stories (see [Typechecking](../typechecking.md)), and the same package exports the control constructors for richer [controls](../controls.md).

Reach for the Typed form when you want type safety or the control constructors; otherwise the Default form is all you need.
