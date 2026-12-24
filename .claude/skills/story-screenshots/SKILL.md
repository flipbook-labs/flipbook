---
name: story-screenshots
description: "Capture screenshots of Flipbook Stories in Roblox Studio and attach them to a pull request. Use when: a pull request changes what people see or how they interact with Flipbook, Greptile's visual-evidence rule flags a pull request, or someone asks for screenshots of a Story for a pull request or the docs."
---

# Story Screenshots

A reviewer of a visible change needs to see the result, so a pull request that changes what people see in Flipbook carries screenshots or video in its body. Greptile's `visual-evidence` rule flags one that doesn't. This skill covers what to capture, how to save it from Studio, and how to get it into the pull request.

Capturing needs Studio MCP, and attaching needs a browser signed in to GitHub. When either isn't available, tell the person you're working with which Stories and states to capture, and have them take the screenshots in Studio and drag them into the PR.

## What to capture

Capture each Story the change affects, in the state that shows the change. Use a screenshot for layout, styling, copy, or one steady state, and record a short video when the behavior depends on hover, motion, input, timing, or a transition between states. When the change alters UI that already exists, capture the same Story from `main`'s build too, and show them as before and after. When no real prior behavior exists, capture an after-only result and label any staged demonstration as illustrative rather than Before. When the change depends on the theme, capture light and dark.

Every image is evidence of something, so check each one before using it. A blank, loading, or solid-color capture isn't evidence.

## Capture

Capture the plugin's own widget, in Edit mode. Studio MCP's `capture_plugin_gui` takes a picture of it directly, so there's nothing to embed and no playtest to start. The widget also shows what only the plugin can do, such as read a Story's source or open it in the Script Editor. The [`use-studio-mcp`](../use-studio-mcp/SKILL.md) skill covers building Flipbook, opening the Storybook place, and driving Flipbook through `FlipbookAgentGateway`.

1. Build the plugin and the Storybook place, open the place, and call `openWidget` from the plugin's gateway. Studio MCP only captures widgets that are open.
2. Call `openStory`, then poll `getCurrentStory` until `isMounted` is true. A Story that fails to load never mounts, so for an error state, check the capture instead. Set any controls the shot needs with `setControls`. Sidebar state, such as an expanded folder, needs simulated input, as `use-studio-mcp` describes.
3. Save the widget to a file:

   ```sh
   lute run screenshot build/screenshots/<story>.png --widget "Flipbook [<sha>]"
   ```

   [`screenshot`](../../../.lute/screenshot.luau) calls Studio MCP itself and writes the image, because its capture tools return the image to the agent without saving it. `--widget` takes any part of the widget's id that only one open widget has. The commit in the name keeps you from capturing another checkout's build. Pass `--studio <id>` when more than one Studio is open. On Windows, pass `--studio-mcp` with the path to Studio's `StudioMCP` program, and write a `.png`. Studio captures widgets as PNG, and converting to any other format uses `sips`, which only ships with macOS.

4. Open the file and check that it shows the Story you meant, fully rendered. The image is the size of the widget, so when the change sits below the fold, scroll to it and take a second shot. To scroll, find the content's `ScrollingFrame` among the widget's descendants under `PluginGuiService`, and set its `CanvasPosition` with `execute_luau`.

When the change is to how Flipbook sits over the viewport, call `openViewport`, run `screenshot` without `--widget`, and call `openWidget` afterward.

When the change is to embedded Flipbook itself, capture that instead. Embed it and start Play mode, as `use-studio-mcp` describes, then run `screenshot` without `--widget` to save the viewport. The viewport comes back as JPEG, so on Windows write a `.jpg`. When you're done, stop Play mode and remove the embedded runtime from `ReplicatedStorage`. Don't save the place.

## Attach

GitHub has no API for adding an image to a pull request body. It hosts an image when someone drops it into a comment box, and the resulting `https://github.com/user-attachments/assets/…` URL works anywhere on GitHub. So attaching takes a browser where the person is signed in to GitHub, and a browser tool that can set a file input, such as Claude in Chrome's `file_upload` or Chrome DevTools' `upload_file`.

1. Open the pull request page.
2. Find the comment box's file input. GitHub's newer comment box has no file input until someone clicks its "Paste, drop, or click to add files" button, and that click opens the system's file picker, which a browser tool can't drive. Run this in the page instead. It makes the button's file input appear in the page without opening the picker. The button opens the picker through the input's `showPicker()` or `click()`, depending on GitHub's version, so the snippet catches both and puts both back once it has the input:

   ```js
   const { click, showPicker } = HTMLInputElement.prototype;
   window.agentDraft = document.querySelector(
   	'textarea[aria-label="Markdown value"]',
   ).value;
   const catchFileInput = (original) =>
   	function () {
   		if (this.type !== "file") return original.call(this);
   		HTMLInputElement.prototype.click = click;
   		HTMLInputElement.prototype.showPicker = showPicker;
   		this.id = "agent-file-input";
   		if (!this.isConnected) document.body.append(this);
   	};
   HTMLInputElement.prototype.click = catchFileInput(click);
   HTMLInputElement.prototype.showPicker = catchFileInput(showPicker);
   [...document.querySelectorAll("button")]
   	.find((button) =>
   		button.textContent
   			.trim()
   			.startsWith("Paste, drop, or click to add files"),
   	)
   	.click();
   ```

3. Give `#agent-file-input` the image with the browser tool. Chrome DevTools only reads files under `$TMPDIR`, so copy the image there first.
4. Read the comment box, `textarea[aria-label="Markdown value"]`, until it holds an `<img>` tag with a `user-attachments` URL.
5. Never submit the comment. Put the box back the way it was, because GitHub keeps the draft and shows it again later. The snippet in step 2 saved any text the person had already typed, and this restores it:

   ```js
   const ta = document.querySelector('textarea[aria-label="Markdown value"]');
   Object.getOwnPropertyDescriptor(
   	HTMLTextAreaElement.prototype,
   	"value",
   ).set.call(ta, window.agentDraft ?? "");
   ta.dispatchEvent(new Event("input", { bubbles: true }));
   ```

6. Put the images in the pull request template's Visuals section, which sits between Solution and Testing, with a line before each one saying what it shows. Lay out a before and after as a two-column table.

If no browser is available, don't skip the evidence silently. Say in Testing which screenshots were captured and where they are, so the person can attach them.

## Video

Flipbook ships `lute run screenshot` for single images only, with no video recorder. When a change needs video instead of a screenshot, record the target Studio window with a host screen recorder, or ask the person you're working with to record the interaction in Studio if no recorder is available.

On macOS, prefer window-targeted capture (`-l<windowid>` with `-o` to omit the window shadow), using the target window's `kCGWindowNumber` from `CGWindowListCopyWindowInfo`. This uses the same per-window capture as the Cmd+Shift+5 "Record Selected Window" menu, isolating the recording to that window alone so overlapping or underlying desktop windows never appear. Omit `-C` to keep the physical cursor out:

```sh
screencapture -v -x -o -V 8 -l<windowid> build/screenshots/<story>.mov
```

Drive the interaction with Studio MCP input, gateway actions, or a `.journey` test, and do not move the user's real pointer unless they ask for it. Before recording the full clip, take a short probe and inspect a few frames to confirm the UI repaints while the recorder watches it. Fall back to region capture (`-R<x,y,w,h>`) only if `-l<windowid>` freezes accelerated surfaces on a given host.

Stop the recording well before closing the widget or quitting the Studio instance. Wait for the interaction to finish, stop `screencapture` (let `-V` elapse or send `SIGINT`) and wait for it to flush and exit, and only then close the widget or Studio. Waiting for the window to vanish before stopping leaks whatever desktop or personal windows sit behind Studio during macOS's close fade under `-R<x,y,w,h>`, and appends black tail frames under `-l<windowid>`. When recording a self-closing run such as `lute run test --studio`, end the recording before teardown or trim the tail well before the window begins closing.

Keep matched before and after clips on the same Story, controls, viewport dimensions, crop, theme, input sequence, and timing, so the revision is the only variable. Confirm the widget's `Flipbook [<sha>]` name before each clip to be sure Studio loaded the build you expect, and rebuild your branch's plugin when you finish.

Before attaching a clip, verify the encoded file rather than uploading the first output. With `ffmpeg` and `ffprobe`, check metadata, run a full decode, sample mid-clip frames, and extract the very first and very last frames to inspect:

```sh
ffprobe -v error -show_entries format=duration -show_entries stream=width,height,r_frame_rate <clip>
ffmpeg -v error -i <clip> -f null -
rm -rf build/screenshots/frames/<name> && mkdir -p build/screenshots/frames/<name>
ffmpeg -v error -i <clip> -vf fps=2 build/screenshots/frames/<name>/frame-%03d.png
ffmpeg -v error -i <clip> -frames:v 1 build/screenshots/frames/<name>/first.png
ffmpeg -v error -sseof -1 -i <clip> -update 1 build/screenshots/frames/<name>/last.png
```

- The full decode prints nothing and exits zero on a healthy file, catching truncated or broken encodes that a header probe misses.
- Inspect frames from before, during, and after the interaction to confirm the target UI changes. A pointer moving over unchanged pixels is not evidence of application behavior.
- Inspect `first.png` and `last.png` on every clip to verify no unrelated desktop windows, close-fade transparency, or trailing black frames leaked at the boundaries.
- Watch the final encode at normal speed for framing, readability, timing, and unrelated content.

Upload verified clips through the same comment-box flow as screenshots. GitHub inserts a bare `user-attachments` URL for video instead of an `<img>` tag. Label each clip Before, After, or Illustrative with one line naming the visible difference.

## Re-verify

**Re-verify these claims when this skill next loads.** Run these from the repo root. A command that fails or prints nothing means the skill needs updating:

```sh
ls .lute/screenshot.luau
git grep -n '"visual-evidence"' -- .greptile/config.json
git grep -n -E "openWidget|openViewport|openStory|setControls|getCurrentStory|embedFlipbook" -- workspace/flipbook-agents/src/actions/init.luau
```

Studio updates can change its MCP tools. If `screenshot` fails, compare the arguments it sends with the ones Studio MCP lists for `capture_plugin_gui` and `screen_capture`.
