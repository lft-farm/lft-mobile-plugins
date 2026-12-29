---
name: mobile-ui-review
description: Review a native or cross-platform iOS or Android app screen, mockup, or implementation for layout, accessibility, touch, and platform navigation. Use when evaluating mobile UI on handset or tablet form factors.
---

# Mobile UI review

Use the screen, build and target devices named in the request. If running a build is possible, collect target dimensions, OS, orientation and font scale with the relevant screenshots or observations. Mark review from an image or source as such.

1. Follow a real task from entry to completion and back. Check system bars, cutouts, keyboard insets, scroll restoration, and the bottom actions at large text sizes. Include a compact layout and a wide or rotated layout if supported. Test by focusing the last editable field rather than inspecting only the idle layout.
2. Check reachable controls, hit targets, overlapping gestures, focus order, and accessible labels or state announcements. Try a cancellation and rapid repetition on changed touch controls. Use platform guidance for hit areas and account for controls users may operate with different fingers.
3. On Android exercise system Back from the keyboard, transient UI and detail screens, following the topmost UI first. Check both a discrete Back press and, on supported devices, committing and cancelling the edge gesture. On iOS exercise Back and the interactive edge swipe if the navigation supports it.
4. Report each finding with its location, reproduction, impact, expected behavior and observed target. Mark checks as open when the needed device, input mode or accessibility setting is unavailable.

## Small icons and enlarged hit targets

For a small icon button or a control with extra tappable padding, compare its reported bounds with the intended hit area on each tested layout. Skip purely decorative icons. If only a mockup or screenshot is available, leave tap behavior unverified.

- Use a safe test state if either action could change data. Tap the center, then restore that state before each edge tap. Aim just inside the intended boundary toward each neighboring control, outside the visible glyph where possible. A reported frame can shrink in a toolbar, so deriving the test points from that frame alone can miss the lost padding.
- For a centered 44 pt target, tapping 21 pt left or right of center lands 1 pt inside the intended edge. Adapt the offsets to the intended size, alignment and units. Use the top or bottom edge for vertically adjacent controls.
- Check that each tap triggers the intended action exactly once and leaves the neighbor untouched. For Share beside Close, dismissing the share view should reveal the original screen. If another control responds, verify the input coordinates before diagnosing overlap. Record the input method, tap location and observed action.

## Stack details worth checking

- Flutter uses `SafeArea`, `MediaQuery`, focus and scroll APIs. Check how nested routes consume Back.
- SwiftUI uses safe-area insets, Dynamic Type, accessibility modifiers and `NavigationStack`. For UIKit interoperability check the effect on responder and focus behavior.
- Compose uses window insets, Material components and a navigation back stack. Verify scoping for `BackHandler` or `PredictiveBackHandler` and whether the IME consumes the initial Back.
- React Native behavior depends on its native stack, keyboard configuration and safe-area provider. Unity mobile UI needs device safe areas, a tested touch input configuration and a readable control layout.
