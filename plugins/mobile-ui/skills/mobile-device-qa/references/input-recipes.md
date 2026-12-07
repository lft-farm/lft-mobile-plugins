# Target and input recipes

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

Record the OS version and navigation mode, simulator/emulator/device, input method, and expected versus observed outcome. Note which Back path was exercised. In a list/detail flow, record whether one Back action restored the same scroll position. Attach a screenshot, short recording, or test result when available. If a gesture lacks automation, use the same explicit sequence for a manual check and record the device observed.

References: [Flutter integration tests](https://docs.flutter.dev/testing/integration-tests), [Flutter predictive Back](https://docs.flutter.dev/platform-integration/android/predictive-back), [Apple XCUIElement](https://developer.apple.com/documentation/xcuiautomation/xcuielement), [Compose predictive Back](https://developer.android.com/develop/ui/compose/system/predictive-back-setup).
