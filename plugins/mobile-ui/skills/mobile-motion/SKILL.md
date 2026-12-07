---
name: mobile-motion
description: Design or implement motion for touch UI in iOS and Android apps. Use for screen transitions, gestures, loading and feedback animations, or requests to make an app interaction feel smoother.
---

# Mobile motion

Start with what the person is trying to do and what must stay recognizable across the transition. Inspect the current navigation, gesture recognizers, design system, motion tokens and accessibility settings before proposing changes.

- For design requests, name a small set of patterns with a meaningful trade-off for each. Use terms such as shared-element transition, bottom sheet, spring, drag to reorder, and swipe action to describe the intended behavior.
- For implementation requests, specify the trigger, origin and destination, timing or finger tracking, end state, and who owns the transition. Record what happens on cancellation, a second touch, and a reverse transition. Preserve content identity and scroll position when returning to a list.
- Drive visual state and navigation from the same source of truth. A pending transition must not allow duplicate navigation, commands or state changes. Determine if inputs should be ignored, combined or handled independently for this interaction.
- Provide a fallback when the OS requests reduced motion. Preserve feedback and completion cues. Use a cut or restrained fade when large scale or translation would be uncomfortable. Keep Android system Back handling in the navigation host so gesture progress and cancellation can reach it.
- Verify each changed touch path with `mobile-device-qa` or apply the equivalent test contract already used by the project.

## Implementation starting points

| Stack | Inspect first |
|---|---|
| Flutter | Existing routes, stable `Hero` tags, `MediaQuery.disableAnimationsOf`, and `PopScope` for routes that genuinely need to block Back. |
| Swift / SwiftUI | `NavigationStack` and iOS 18+ `matchedTransitionSource` / `.navigationTransition(.zoom(...))` for navigation. Read `accessibilityReduceMotion`. Use `matchedGeometryEffect` for in-view layout changes. In UIKit check `UIAccessibility.isReduceMotionEnabled` and the existing navigation transition delegate. |
| Kotlin / Jetpack Compose | `NavHost` in Navigation Compose, `SharedTransitionLayout` with `sharedElement` / `sharedBounds`, and the system animator duration scale. Preserve predictive Back and respect existing dependency versions. |
| React Native | Existing navigation, Gesture Handler and Reanimated setup. Use their supported reduced-motion settings when present. |
| Unity | Existing uGUI or UI Toolkit and Input System configuration. Keep game time, UI animation time, and pointer ownership distinct where pause or multi-touch affects them. |
