---
name: mobile-device-qa
description: Write, run, and report mobile app E2E tests for touch, multi-touch, gestures, and system navigation on iOS or Android. Use when building or validating app flows on a simulator, emulator, or physical device, including off-target taps on a letterboxed iPad.
---

# Mobile device QA

Test the installed app from visible controls through the changed flow. Log the build, target OS and model, input source, result, and evidence. Distinguish synthetic input in a UI framework, OS automation, and physical touch.

## Required on relevant changes

- **Coordinate input.** When a screenshot shows bars around the app or a tap lands on a neighbor, [check the input frame](references/input-recipes.md#letterboxed-ipad) before reporting a hit-target bug. Prefer a stable element identifier. For coordinate input, verify two separated targets and check drag endpoints independently. Apply a bar offset only when mapping from the full image to a confirmed app-local frame.
- **Overlapping touches.** For a changed gesture, multi-touch surface, or concurrently tappable controls that share navigation or state, add an E2E case with distinct pointer IDs. The first contact must still be down when the second begins. Exercise a representative same-target or different-target pair based on the UI, then assert the visible result and the absence of duplicate effects. Add reversed release order or cancellation when either can change the outcome. Serial taps are a separate case.
- **System Back on Android.** For changes to navigation, gestures, modals, or keyboard handling, exercise the OS Back input in addition to any on-screen Back control. Check that the expected topmost element closes, the app stays on the correct screen, and list state is restored. On a supported gesture-navigation target, test predictive Back cancel and commit separately. Test the app's root behavior if the change can affect it.
- **Boundaries.** If automation cannot generate the needed event or the target is unavailable, keep the check open and record the exact device steps. A widget test, simulated platform callback, or screenshot supports its own claim only.

Use [target and input recipes](references/input-recipes.md) to select test APIs and document the level of coverage.
