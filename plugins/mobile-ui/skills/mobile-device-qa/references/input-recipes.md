# Target and input recipes

## Letterboxed iPad

A portrait screenshot can contain a landscape app. A tap command may take landscape app points even when the screenshot covers the whole device.

1. Confirm the foreground app, window, orientation and current layout. Use the original screenshot dimensions in pixels. Undo any preview scaling or cropping first. Identify the app rectangle from the window bounds and visible edges. A dark background or safe-area inset alone is insufficient evidence of a bar.
2. Check the input command's origin, axes, units and extent. For device-wide input, use the entire display including bars. For app-local input, use the displayed app rectangle. Skip conversion for element actions or coordinates already in the command's frame. If the frames differ by rotation, align their axes first. Remeasure after rotation, resizing or switching input methods.
3. For matching axes and a top-left origin, let `(L, T, W, H)` be the corresponding rectangle in screenshot pixels and `(w, h)` the command's extent in its own units. For a point `(x, y)` inside that rectangle, send `((x - L) * w / W, (y - T) * h / H)`. Round only at the end if required. Reject points outside the rectangle. This mapping already accounts for scale.
4. Try two harmless, reversible selections near opposite corners. Check the selected item after each and reset between probes. A center tap can pass with both mappings. For a drag, verify the source and destination by the resulting move. Record the frame, sent coordinates and observed targets for each input method. If the mapping is uncertain, report the automation gap and confirm by element or manual touch before attributing a miss to the app.

### Regression examples

| Capture and input | Screenshot pixels | Expected input |
|---|---|---|
| 2064 × 2752 capture, landscape app rectangle (0, 602, 2064, 1548), app-local 1376 × 1032 points | (480, 1260), (1584, 1678) | (320, 439), (1056, 717) |
| Same capture, device-wide 1032 × 1376 points | (480, 1260) | (240, 630) |
| Full-screen 1334 × 750 capture, 667 × 375 points | (402, 318), (932, 522) | (201, 159), (466, 261) |

For the first case, sending (240, 630) can select the row below. In the second case that same coordinate is correct. Use measured bounds for each run.

## Two contacts with overlap

A minimum sequence is `A down → B down → A up → B up`. Use separate hit targets when they share state, such as two cards that can both open the same stack. Release the contacts under the same navigation state where possible, then verify that returning once reaches the original screen. For a pinch, move both contacts apart or together before releasing and assert the scale or a visible outcome.

| Stack | App-level automation | OS and device checks |
|---|---|---|
| Flutter | Run `integration_test` on a mobile target. Create two gestures with `tester.createGesture()` and send explicit `down` / `up` for both; the tester assigns distinct pointer IDs. Pump after both releases when testing a same-frame navigation race. | Test with the target's Back control or edge gesture. `handlePopRoute` tests dispatch into Flutter and belongs in a separate result. |
| Swift / SwiftUI | XCTest can drive an installed app. Use `XCUIElement.pinch` for pinch flows and `twoFingerTap()` for two fingers on one element. Test arbitrary contacts on two controls manually when the available automation cannot target both. | Test the interactive iOS Back swipe separately when the app supports it. Capture the results of committing and reversing the swipe. |
| Kotlin / Jetpack Compose | In an instrumented test, inject with `performTouchInput` and distinct IDs on a common ancestor so both targets receive the same gesture stream. Assert the expected destination and then the restored previous screen. | Use UI Automator `UiDevice.pressBack()` or Android `UiAutomation` for the OS Back button. On a target in gesture navigation mode, drag from the edge partway, reverse before release, and verify no pop. Then swipe to commit and assert one pop. |
| React Native | Prefer a driver with genuine multi-pointer actions. Inspect whether the installed build uses a native or JS-driven gesture handler before selecting the assertion point. | Use native Back input for the platform path, including predictive Back if supported by the installed stack. |
| Unity | Exercise pointer offsets and IDs using the configured Input System. Validate against the actual UI event modules and canvas used in the build. | Check two fingers and the published game controls on a phone for OS edge-gesture conflicts. |

## Results to record

Record the OS version and navigation mode, simulator/emulator/device, input method, and expected versus observed outcome. Note which Back path was exercised. In a list/detail flow, record whether one Back action restored the same scroll position. Attach a screenshot, short recording, or test result when available. If a gesture lacks automation, ask for the same explicit sequence as described in [What still goes to the user](screen-operation.md#what-still-goes-to-the-user) and record the device observed.

References: [Flutter integration tests](https://docs.flutter.dev/testing/integration-tests), [Flutter predictive Back](https://docs.flutter.dev/platform-integration/android/predictive-back), [Apple XCUIElement](https://developer.apple.com/documentation/xcuiautomation/xcuielement), [Compose predictive Back](https://developer.android.com/develop/ui/compose/system/predictive-back-setup).
