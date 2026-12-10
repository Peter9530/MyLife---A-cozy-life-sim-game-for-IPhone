# Uploading MyLife to TestFlight

The project is ready to upload. CI already builds an unsigned Release archive on every push, and `ReleaseTests` checks the version, the privacy manifest, the encryption answer and the launch screen. Signing and uploading need an Apple Developer account and a Mac with Xcode 16 or newer, so those steps are done by hand.

## Already done in the project

| What | Where | Value |
|---|---|---|
| Version | target MyLife › General | 1.0 (build 1) |
| App icon | `MyLife/Resources/Assets.xcassets/AppIcon.appiconset` | one 1024×1024 PNG, RGB, no transparency |
| Launch screen | `MyLife/Info.plist` (`UILaunchScreen`) | background colour + logo |
| Privacy manifest | `MyLife/Resources/PrivacyInfo.xcprivacy` | no tracking, no data collected; one required-reason API (system boot time, reason 35F9.1, used to space out sound effects) |
| Encryption | build setting `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption` | `NO`, so App Store Connect won't ask about export compliance |
| Devices | iPhone only, portrait, iOS 17+ | |

## 1. Change the bundle id (do this first)

The bundle id is still the placeholder **`com.YOURNAME.mylife`**. It must be unique and must match the app you create in App Store Connect.

1. Open `MyLife.xcodeproj` in Xcode.
2. Select the **MyLife** target › **Signing & Capabilities**.
3. Tick **Automatically manage signing** and choose your **Team**.
4. Set **Bundle Identifier**, e.g. `com.<yourname>.mylife`.
5. Do the same for the **MyLifeTests** target (`com.<yourname>.mylifeTests`).

Commit this change. CI builds unsigned, so it doesn't care about the team or the id.

## 2. Create the app in App Store Connect

1. Go to [App Store Connect](https://appstoreconnect.apple.com) › **Apps** › **+** › **New App**.
2. Platform **iOS**. Name: "MyLife" may already be taken; the App Store name can differ from the name under the icon (`CFBundleDisplayName` stays "MyLife").
3. Primary language **Danish**, bundle id from step 1, SKU anything (e.g. `mylife-001`).
4. Under **App Privacy**, answer **Data Not Collected**. This matches the privacy manifest.
5. Fill in the **age rating** questionnaire. There's no violence, gambling or user-generated content, so it should come out as 4+.

## 3. Archive and upload (on the Mac)

1. In Xcode's toolbar, pick **Any iOS Device (arm64)** as the destination.
2. **Product › Archive**. When it's done, the Organizer opens.
3. **Distribute App** › **App Store Connect** › **Upload**. Keep the defaults (automatic signing, upload symbols).
4. Wait for the email saying the build has been processed (usually 10–30 minutes).

For every later upload, raise **Build** (target › General, i.e. `CURRENT_PROJECT_VERSION`) to 2, 3, … App Store Connect rejects a build number it has seen before. Raise **Version** (1.0 → 1.1) for a new release.

## 4. TestFlight

1. In App Store Connect › your app › **TestFlight**, the build shows up once it's processed.
2. **Internal testing:** add yourself and others on your team. They can install through the TestFlight app straight away.
3. **External testing** (friends without a developer account): create a group, add the build, and fill in **Test Information** (what to test, a contact email). The first external build goes through a short beta review.

## 5. Check on a real iPhone before inviting testers

The game has never run on a device or in the simulator outside CI, so look at these first:

- **A full first session:** the welcome gift, cleaning and repairing, the first guest, the town map, a job shift.
- **The farm and the zoo** (milestones 10–11), e.g. with a save that has enough levels. The timers keep running while the app is closed.
- **Accessibility** (milestone 12):
  - **VoiceOver:** the house gets a button for each thing you can tap, and toasts are read out loud.
  - **Larger Text** (Settings › Accessibility › Display & Text Size): popups and full-screen views stop growing at a sensible size.
  - **Reduce Motion:** popups and screens fade instead of zooming or sliding, coins don't fly across the screen, and idle bobbing stops.
- **Sound and music** on and off (Menu).
