---
name: app-icon-check
description: Check app icons before Google Play or App Store submission, including updates, resubmissions and metadata rejections. Verify listing artwork, Android AAB/APK launcher resources including Unity defaults, iOS AppIcon and installed appearance. Use for 申請前確認, ランチャーアイコン and アイコンの表示確認.
---

# App icon check

For a release, identify the developer account, application ID, platform, version and build. Check the exact artifact selected for submission. Keep its digest with the results. Use the intended artwork for that release and brand as the reference.

Record three separate findings. A listing screenshot cannot establish what the device will display.

1. **Listing** — inspect the selected Play listing or App Store Connect build icon and relevant variants. Confirm intentional differences such as masking, theme or region.
2. **Artifact** — inspect the final application as described below. Resolve missing artwork, placeholders, incorrect brands and stale fallbacks before submission. Repeat after rebuilding.
3. **Installed app** — use an authorized test device or emulator, confirm the installed ID and build, then inspect both the home screen and app drawer or App Library. Check clipping, recognizable artwork and whether the icon opens the correct app. Use a clean test profile if launcher caching is suspected. Preserve existing user data. Report device, OS and install source. Keep emulation, local signing, test distribution and store installations distinct.

For each finding record verified, failed or unverified with evidence. If a required check is blocked, state what remains and why. These checks grant no permission to upload, resubmit or publish.

## Android

- Inspect merged application and launcher activity or alias overrides for `android:icon` and any `android:roundIcon`. Check supported densities, legacy bitmaps, adaptive background and foreground, and monochrome if supplied. A shared adaptive resource can serve round masks. Check visible fallbacks even when the current device chooses the adaptive version.
- In Unity, inspect Android Player Settings for Adaptive, Round and Legacy. A generic icon assignment or correct editor preview can still leave default bitmaps in generated resources. Fix the source or repeatable export step and regenerate.
- For AABs use [bundletool](https://developer.android.com/tools/bundletool) to validate and build a local universal APK. Use a new private QA directory. The APK may use a debug signature. Check device-specific splits separately when applicable.

```sh
bundletool validate --bundle="$AAB"
bundletool build-apks --bundle="$AAB" --output="$QA/test.apks" --mode=universal
unzip -p "$QA/test.apks" universal.apk > "$QA/test.apk"
aapt2 dump badging "$QA/test.apk"
python3 "$SKILL_DIR/scripts/inspect_apk.py" "$QA/test.apk" "$QA/icons"
```

Set `SKILL_DIR` to this skill, and put the Android SDK Build Tools on PATH. The helper follows icon references, XML layers and aliases, exporting bitmaps and XML tree reports for visual review. For a known placeholder, optionally append `--reject /path/to/default.png` (repeatable, requires Pillow). Matching decoded pixels at the same size fail the check. A different size, recoloring, vector or an unsupported resource format needs visual or manual verification. Inspect target-specific resources in Android Studio if resolution is incomplete. Compare with the [adaptive icon guidance](https://developer.android.com/develop/ui/views/launch/icon_design_adaptive).

## iOS and iPadOS

Check the release target and configuration, the selected [app icon](https://developer.apple.com/documentation/xcode/configuring-your-app-icon) and supported device families. Inspect the main app in the archive or exported IPA, its compiled assets and generated Info.plist icon declarations. Account for asset catalogs, Icon Composer and intentional alternate or themed icons. Loose PNGs alone do not describe every modern build. Match the processed build in App Store Connect. Record any different signing or build used for device checks and leave the submitted build unverified until confirmed.
