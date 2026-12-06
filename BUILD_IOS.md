# Building & Releasing iOS — Matnbebin

> **Host Requirement:** Compiling, code-signing, and running iOS binaries or extensions requires **macOS** with **Xcode 16+** and CocoaPods. Windows/Linux hosts cannot execute `xcodebuild`.

---

## 1. Prerequisites (macOS)

1. Install Xcode (with iOS 16.1+ SDK) and CocoaPods (`sudo gem install cocoapods`).
2. Run codegen and dependency installation from project root:
   ```bash
   flutter pub get
   flutter gen-l10n
   dart run pigeon --input pigeons/native_bridge.dart
   cd ios && pod install && cd ..
   ```

---

## 2. Xcode Targets & App Group Setup

The main `Runner` target already registers all Swift bridge, audio, PiP, Live Activity, and `Runner.entitlements` files in `ios/Runner.xcodeproj/project.pbxproj`.

To activate system audio capture via ReplayKit on physical iOS devices, add the extension target in Xcode (`ios/Runner.xcworkspace`):

1. **Open `ios/Runner.xcworkspace` in Xcode.**
2. **Runner Target Signing & Capabilities:**
   - Set Bundle Identifier: `com.matnbebin.matnbebin`
   - Set Deployment Target: `16.1`
   - Add capability **App Groups** → `group.com.matnbebin.app`
   - Verify **Background Modes** → `Audio, AirPlay, and Picture in Picture` (strictly paired with active PiP playback per App Store Guideline 2.5.4).
3. **Add Broadcast Upload Extension Target:**
   - **File → New → Target → Broadcast Upload Extension** (uncheck "Include UI Extension").
   - Product Name: `MatnbebinBroadcastExtension`
   - Bundle Identifier: `com.matnbebin.matnbebin.BroadcastExtension`
   - Replace generated files with:
     - `ios/MatnbebinBroadcastExtension/SampleHandler.swift`
     - `ios/MatnbebinBroadcastExtension/Info.plist`
     - `ios/MatnbebinBroadcastExtension/MatnbebinBroadcastExtension.entitlements`
     - Also include `ios/Runner/Bridge/AppGroupAudioRingBuffer.swift` in the `MatnbebinBroadcastExtension` Compile Sources build phase.
   - Enable **App Groups** → `group.com.matnbebin.app` on `MatnbebinBroadcastExtension`.
4. **Optional Widget Extension (Dynamic Island UI):**
   - `MatnbebinLiveActivity.swift` already declares `MatnbebinActivityAttributes` inside `Runner`. To customize Lock Screen / Dynamic Island UI beyond default status handling, add a Widget Extension target sharing `MatnbebinActivityAttributes`.

---

## 3. Build Commands (macOS)

```bash
flutter build ios --no-codesign
# Or archive via Xcode / fastlane for TestFlight & App Store:
flutter build ipa --release
```

---

## 4. App Store Review Notes

- **ReplayKit Broadcast:** Uses official `RPSystemBroadcastPickerView` without bypassing user prompts. `SampleHandler` stays under ~15 MB RAM (well below iOS's ~50 MB extension limit).
- **No Fake Overlays:** Matnbebin explicitly states that iOS forbids drawing overlays above third-party apps and offers Picture-in-Picture (`AVPictureInPictureController`), Live Activities, and In-App Live Captions.
- **Guideline 2.5.4:** Ensure reviewers test Picture-in-Picture playback when background mode is active.
