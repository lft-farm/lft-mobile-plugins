---
name: mobile-device-qa
description: Write, run, and report E2E tests for iOS and Android apps and their desktop companion apps, covering touch, multi-touch, gestures, system navigation, and off-target taps on a letterboxed iPad. Use when building or validating app flows on a simulator, emulator, physical device, or desktop screen, including with Computer Use, and before asking the user to check an app by hand or listing manual steps in a report. Not for pages that only run in a browser.
---

# Mobile device QA

Test the installed app from visible controls through the changed flow. Log the build, target OS and model, input source, result, and evidence. Distinguish synthetic input in a UI framework, OS automation, Computer Use, and physical touch.

## Operate the screen yourself

Keep the user out of the loop wherever a tool can do the step. Use a simulator or emulator first, then the physical device's own automation, then Computer Use for what is left on screen. Get approval through the tool before operating the user's desktop. Ask the user only for steps that none of these can do, one action at a time, with the expected result shown. Follow [screen operation](references/screen-operation.md) for the tool on each host, access, restoring the app, and refused actions.

## Required on relevant changes

- **Coordinate input.** When a screenshot shows bars around the app or a tap lands on a neighbor, [check the input frame](references/input-recipes.md#letterboxed-ipad) before reporting a hit-target bug. Prefer a stable element identifier. For coordinate input, verify two separated targets and check drag endpoints independently. Apply a bar offset only when mapping from the full image to a confirmed app-local frame.
- **Overlapping touches.** For a changed gesture, multi-touch surface, or concurrently tappable controls that share navigation or state, add an E2E case with distinct pointer IDs. The first contact must still be down when the second begins. Exercise a representative same-target or different-target pair based on the UI, then assert the visible result and the absence of duplicate effects. Add reversed release order or cancellation when either can change the outcome. Serial taps are a separate case.
- **System Back on Android.** For changes to navigation, gestures, modals, or keyboard handling, exercise the OS Back input in addition to any on-screen Back control. Check that the expected topmost element closes, the app stays on the correct screen, and list state is restored. On a supported gesture-navigation target, test predictive Back cancel and commit separately. Test the app's root behavior if the change can affect it.
- **Boundaries.** If automation cannot generate the needed event, try Computer Use when a pointer can produce it; a desktop click does not replace multi-touch. If a step remains or the target is unavailable, keep the check open and ask as described in [What still goes to the user](references/screen-operation.md#what-still-goes-to-the-user). Do not end with a bare list of steps. A widget test, simulated platform callback, or screenshot supports its own claim only.

Use [target and input recipes](references/input-recipes.md) to select test APIs and document the level of coverage.
