# Operating the screen yourself

Use this before asking the user to check something on a screen. A list of steps handed to the user stalls when they cannot tell what the correct result looks like. Operating the app yourself also finds defects that a written step list hides.

## Pick the tool

Take the first row that can reach the step. Move down only for the part it cannot reach, then return to the higher row.

| Order | Means | Use it for |
|---|---|---|
| 1 | Simulator or emulator, through the UI test framework or the host's device tool | App flows, layout, state restoration, most gestures |
| 2 | Physical device, through its own automation (XCUITest, `adb`, UI Automator) | Behavior that differs on hardware or needs the installed release build |
| 3 | Computer Use on the desktop | GUI-only steps: menu bars, desktop companion apps, simulator menus, a device screen mirrored to a desktop window |
| 4 | The user | Only the steps listed under [What still goes to the user](#what-still-goes-to-the-user) |

Check which tools the current session has. Do not conclude from memory that a host lacks Computer Use, and do not claim it without seeing the tool.

| Host | Computer Use, as documented on 2026-12-26 |
|---|---|
| Claude Code | [CLI on macOS](https://code.claude.com/docs/en/computer-use) and [Desktop on macOS and Windows](https://code.claude.com/docs/en/desktop#let-claude-use-your-computer). Off in the CLI until enabled. Desktop also has an [iOS Simulator pane](https://code.claude.com/docs/en/desktop-ios-simulator), which belongs to row 1. |
| Codex | [Computer Use in the desktop app](https://learn.chatgpt.com/docs/computer-use) on macOS and Windows, in supported regions. On Windows it takes over the active desktop. |
| Google Antigravity | The official documentation found covers [browser use](https://antigravity.google/docs/browser) only. Press reports describe a macOS Computer Use preview. Use it if the running build offers it; otherwise finish rows 1 and 2 and report the remaining step. |

If the tool exists but is turned off, ask the user once to enable it. That is a smaller request than the manual check.

## Run the check

1. **Get access.** Request only the target apps through the tool's own approval. Say in one line what you will operate. Prefer background control. Take the whole screen only for a step that background control cannot do, and give it back right after.
2. **Look before touching.** Confirm that the app is not in use. Record its version or build and the state you will restore.
3. **Reach the state by a supported route.** Prefer a launch argument, deep link, or test setting that lasts for one launch over editing saved data. On macOS, `open <app> --args "-<defaults key>" <value>` overrides a user default for that launch only.
4. **Compare each step with an expected result.** Write the expected result first and capture the screen after the action. Reproduce a failure a second time before reporting it. For a time limit, capture on both sides of it.
5. **Verify the fix the same way.** Repeat the failing steps on the fixed build, then launch normally and check that nothing extra appears.
6. **Restore.** Quit the test build, reopen the user's app, confirm that its settings are unchanged, and release the screen.

Announce any step that turns on a camera or microphone, or that sends, buys, or deletes something, and wait for approval. Do not publish captures that show the user's desktop.

If the tool refuses an action, leave it refused. Do not reproduce it with a script or synthetic events. Test the surrounding behavior by another supported route and keep the refused step open.

## What still goes to the user

- Passwords, one-time codes, payments, and operating system permission prompts
- Biometrics, a face in front of the camera, motion, haptics, and genuine finger contact
- Actions the tool refuses, and steps with no available tool

Ask for one action at a time. Show the correct result as a picture or one sentence, then ask whether the screen matches it. "Did it work?" without an expected result is not a usable check.

## Record

Log the input source as Computer Use, separate from UI-framework input, OS automation, and physical touch. A desktop click does not prove multi-touch, edge gestures, or haptics. For a mirrored device, first verify two separated targets as described in [Letterboxed iPad](input-recipes.md#letterboxed-ipad), because the mirrored window has its own input frame.
