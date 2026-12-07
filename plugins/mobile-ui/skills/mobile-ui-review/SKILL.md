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

## Stack details worth checking

- Flutter uses `SafeArea`, `MediaQuery`, focus and scroll APIs. Check how nested routes consume Back.
- SwiftUI uses safe-area insets, Dynamic Type, accessibility modifiers and `NavigationStack`. For UIKit interoperability check the effect on responder and focus behavior.
- Compose uses window insets, Material components and a navigation back stack. Verify scoping for `BackHandler` or `PredictiveBackHandler` and whether the IME consumes the initial Back.
- React Native behavior depends on its native stack, keyboard configuration and safe-area provider. Unity mobile UI needs device safe areas, a tested touch input configuration and a readable control layout.
