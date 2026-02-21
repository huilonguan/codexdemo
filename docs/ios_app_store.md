# iOS App Store Submission Guide

## Prerequisites

- Apple Developer Program account (organization recommended).
- App Store Connect app record created.
- Bundle ID and signing certificates/profiles configured.
- Privacy policy URL and support URL ready.
- App Privacy questionnaire info ready (data collection usage).

## Build & Upload

1. In Flutter project:

```bash
flutter clean
flutter pub get
flutter build ios --release
```

2. Open `ios/Runner.xcworkspace` in Xcode.
3. Set:
- Version (`CFBundleShortVersionString`)
- Build number (`CFBundleVersion`)
- Signing Team + Provisioning
4. Product -> Archive.
5. In Organizer, click `Distribute App` -> `App Store Connect` -> `Upload`.

## App Store Connect Configuration

1. Fill metadata:
- Name, subtitle, description, keywords
- Screenshots (all required device sizes)
- Category, age rating
- Contact info
2. Fill App Privacy details.
3. If using tracking, complete ATT + tracking declarations.
4. Add compliance info (encryption/export compliance).

## TestFlight

1. Select uploaded build.
2. Add internal testers first.
3. Optional: external testers (may require beta review).

## Submit for Review

1. Attach a build to app version.
2. Complete all required sections until no blocking warnings.
3. Click `Submit for Review`.

## Notes

- Apple now requires uploads to be built with recent Xcode/iOS SDK versions; always check current requirement before each release.
- Keep release notes short and specific for each version.
