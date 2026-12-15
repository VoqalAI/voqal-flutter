# voqal_flutter 2.3.0 release checklist

Branch `release/2.3.0` (cut from tag `2.2.0`). Tagged `2.3.0` after the native SDKs
shipped. 2.3.0 was re-cut three times in place by founder decision; the current tag (re-cut r4,
Powered by Voqal pill) vendors the published `VoqalSDK-2.3.0-r4.zip` (sha256
`15fcf6239ef1b06f902756071c0e238da357d139168f904adf5591af41f5b645`, the VoqalAI/voqal-ios
2.3.0 checksum) and resolves the re-published `ai.voqal:voqal-sdk:2.3.0` (aar sha256
`6a78824c7947b15fb3e766987673b4f88d948e8a9f3b4888efe76e0c2e36fbf2`).

2.3.0 is a drop-in over 2.2.0: the only Dart API added is the optional user location
(`VoqalLocation`, `VoqalConfig.userLocation`, `Voqal.setUserLocation`/`clearUserLocation`).
An app on 2.2.0 changes `ref: "2.2.0"` to `ref: "2.3.0"` and nothing else.

## Native heads this branch was verified against
- iOS: VoqalAI/iOS-SDK `feat/question-widget` @ `524b521` (SDKConstants.version 2.3.0).
- Android: VoqalAI/voqal-android `feat/question-widget` @ `275ffa6` (sdkVersion 2.3.0).

`tool/vendor_2_3_0.sh` rebuilds both from those worktrees in one command (iOS
xcframework from source into `ios/Frameworks/`, Android to `~/.m2`). If either native
branch moves, re-run it and redo step 3.

## Before tagging (in order)

1. **Android native published, and verified from the published AAR, not `~/.m2`.**
   - `ai.voqal:voqal-sdk:2.3.0` must be live on
     `https://raw.githubusercontent.com/VoqalAI/voqal-android-maven/main`.
   - `android/build.gradle.kts` already pins `2.3.0`.
   - **Remove the TEMPORARY `mavenLocal()` from `example/android/build.gradle.kts`.**
     Then move the dev build aside so Gradle downloads the published one:
     `mv ~/.m2/repository/ai/voqal/voqal-sdk/2.3.0 ~/.m2/repository/ai/voqal/voqal-sdk/2.3.0.dev`.
   - Check that the AAR Gradle resolved (under
     `~/.gradle/caches/modules-2/files-2.1/ai.voqal/voqal-sdk/2.3.0/`) has the same
     `shasum -a 256` as the published `voqal-sdk-2.3.0.aar`.
2. **iOS native published, then re-vendored from the published zip:**
   `tool/vendor_2_3_0.sh --zip <downloaded VoqalSDK-2.3.0.zip> --skip-android`.
   The script prints the zip's sha256; it must equal the `Package.swift` checksum on
   VoqalAI/voqal-ios 2.3.0. Then `pod install` in `example/ios`.
3. **Rebuild and retest on Flutter 3.35.7** (in `example/`, JDK 17):
   - `flutter analyze` and `flutter test` (root and `example/`);
   - `flutter build ios --simulator` and `flutter build apk --debug`. Delete
     `example/build/app/intermediates/flutter` first: Gradle can repackage a stale
     Dart kernel after a toolchain switch.
   - `./gradlew :voqal_flutter:testDebugUnitTest` (from `example/android`);
   - `xcodebuild test -workspace Runner.xcworkspace -scheme Runner -only-testing:RunnerTests`
     (from `example/ios`, any iOS 16+ simulator);
   - Keep the 3.35.7-resolved `example/pubspec.lock`.
4. Commit, then `git tag -a 2.3.0` (bare, no `v`), push the branch and the tag, and
   fast-forward `main`.

## Versions already bumped
`pubspec.yaml` 2.3.0, `lib/src/voqal_flutter_version.dart` 2.3.0 (a test asserts they
match; native reports it as the wrapper version), podspec 2.3.0, README install ref 2.3.0,
Android dependency `ai.voqal:voqal-sdk:2.3.0`.
