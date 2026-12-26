# Operating the screen yourself

Use this before asking the user to check something on a screen. A list of steps handed to the user stalls when they cannot tell what the correct result looks like. Operating the app yourself can also surface defects along the way.

## Pick the tool

Take the first row that can reach the step. Move down only for the part it cannot reach, then return to the higher row.

| Order | Means | Use it for |
|---|---|---|
| 1 | Simulator or emulator, through the UI test framework or the host's device tool | App flows, layout, state restoration, most gestures |
| 2 | Physical device, through its own automation (XCUITest, `adb`, UI Automator) | Behavior that differs on hardware or needs the installed release build |
| 3 | Computer Use on the desktop | GUI-only steps: menu bars, desktop companion apps, simulator menus, a device screen mirrored to a desktop window |
| 4 | The user | Only the steps listed under [What still goes to the user](#what-still-goes-to-the-user) |

To reach a physical device in row 3, mirror it first. For an iPhone, use [iPhone Mirroring](https://support.apple.com/en-us/120421) on macOS; it has no camera or microphone access and is unavailable in the European Union. For Android, use [device mirroring in Android Studio](https://developer.android.com/studio/run/device).

Check which tools this session has, including tools that must be searched for or loaded first. If the table below lists Computer Use for the host but no such tool appears, treat it as turned off: ask the user once to enable it and name the setting. That is a smaller request than the manual check. A subagent without the tool returns the step to its caller, not to the user.

| Host | Computer Use, checked on 2026-12-26 |
|---|---|
| Claude Code | Documented for the [CLI on macOS](https://code.claude.com/docs/en/computer-use), enabled in `/mcp`, and for [Desktop on macOS and Windows](https://code.claude.com/docs/en/desktop#let-claude-use-your-computer), enabled in Settings. Desktop also has an [iOS Simulator pane](https://code.claude.com/docs/en/desktop-ios-simulator), which belongs to row 1. |
| Codex | Documented for the [desktop app](https://learn.chatgpt.com/docs/computer-use) on macOS and Windows, in supported regions, under **Settings > Computer use**. On Windows it takes over the active desktop. |
| Google Antigravity | The official documentation found covers [browser use](https://antigravity.google/docs/browser) only. A macOS Computer Use preview is reported by the press and is not confirmed here. Use it if the session offers it; otherwise finish rows 1 and 2, then ask for the rest as described below. |

## Run the check

1. **Get access.** Request only the target apps through the tool's own approval. Say in one line what you will operate. Prefer background control. App access does not cover the whole screen: before taking it, say why and for how long, and wait for approval unless the tool's own prompt already covered it. Give the screen back right after.
2. **Look before touching.** If the user is working in the app or on the screen you need, wait or continue with rows 1 and 2. Record the app's version or build, whether it was running, and the state you will restore.
3. **Reach the state by a supported route.** Prefer a launch argument, deep link, or test setting that lasts for one launch over editing saved data. Quit the app first, because a running app does not receive new arguments. `open <app> --args "-<defaults key>" <value>` on macOS and `xcrun simctl launch <device> <bundle id> "-<defaults key>" <value>` on an iOS simulator override what `UserDefaults` reads for that launch; the app can still save a new value. Confirm on screen that the state took effect.
4. **Compare each step with an expected result.** Write the expected result first and capture the screen after the action. Keep the first capture of a failure and try it again. Report it even if it does not recur, with the number of attempts. For a time limit, capture on both sides of it.
5. **Verify the fix the same way.** Repeat the failing steps on the fixed build, then launch normally and check that nothing extra appears.
6. **Restore.** Quit the test build, return the user's app to the state recorded in step 2, including closed if it was closed, confirm that its settings are unchanged, and release the screen.

Announce any step that turns on a camera or microphone, or that sends, buys, or deletes something outside disposable test data, and wait for approval. Do not publish captures that show the user's desktop.

If the tool refuses an action, leave it refused. Do not reproduce it with a script or synthetic events. Test the surrounding behavior by another supported route, then ask for the refused step as described below.

## What still goes to the user

- Passwords, one-time codes, real payments, and permission prompts of the user's own computer or personal device
- On physical hardware: biometrics, a face in front of the camera, motion, haptics, and genuine finger contact
- Actions the tool refuses, and steps with no available tool

In a simulator, emulator, or sandbox, drive the app's permission dialogs, simulated biometrics, and test purchases yourself.

Ask for one action at a time. Show the correct result as a picture or one sentence, then ask whether the screen matches it. "Did it work?" without an expected result is not a usable check, and neither is a bare list of steps at the end of a report. Until the user answers, keep the check open.

## Record

Log the input source as Computer Use, separate from UI-framework input, OS automation, and physical touch. A desktop click does not prove multi-touch, edge gestures, or haptics. For a mirrored device, first verify two separated targets as described in [Letterboxed iPad](input-recipes.md#letterboxed-ipad), because the mirrored window has its own input frame.
