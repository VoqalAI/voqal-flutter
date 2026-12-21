# voqal_flutter 2.3.6 release checklist

Branch `release/2.3.6-prep`, cut from `main` = tag `2.3.5` (`05ab654`). Nothing here is
pushed or tagged yet.

2.3.6 adds Editorial answer text, open-match cards and marketplace cards. All of it is
drawn by the native SDKs, so this plugin only has to bundle native iOS and Android 2.3.6
and report the right version.

## Why every number must be 2.3.6

The engine turns the 2.3.6 features on only when EVERY version in `X-Voqal-SDK-Version`
is 2.3.6 or later (`_clears_floor` / `supports_rich_text` in voqal-engine
`client_version.py`). This plugin sends its version to the native SDK as `wrapperVersion`;
the native SDK builds the header from it and from its own version, on every HTTP request
and on the voice WebSocket handshake:

| Layer | Header today (2.3.5) | Header after this release |
|---|---|---|
| iOS | `flutter-2.3.5/ios-2.3.5` | `flutter-2.3.6/ios-2.3.6` |
| Android | `flutter-2.3.5/android-2.3.5` | `flutter-2.3.6/android-2.3.6` |

This branch already moves the first number. The second number comes from the native
binaries, which are still 2.3.5 here. Until they are 2.3.6 the header is
`flutter-2.3.6/ios-2.3.5` and the engine keeps the new features off.

## Already done on this branch

- `pubspec.yaml`, `lib/src/voqal_flutter_version.dart`, the podspec and the README install
  ref are 2.3.6 (a test keeps the Dart constant equal to `pubspec.yaml`).
- The Android pin is one variable, `voqalAndroidSdkVersion` in `android/build.gradle.kts`.
- The iOS pin is `tool/native_ios_pin.env` (version + zip and device-binary sha256).
- `test/sdk_version_gate_test.dart` proves the headers clear the 2.3.6 floor, with a copy
  of the engine's gate. `tool/engine_gate.py` runs the engine's own code.
- `CHANGELOG.md` has a draft 2.3.6 section.

## Remaining TODOs (all marked `TODO(2.3.6)`; `git grep -n "TODO(2.3.6)"`)

1. `android/build.gradle.kts`: `voqalAndroidSdkVersion` is still `2.3.5`.
2. `tool/native_ios_pin.env` and `ios/Frameworks/VoqalSDK.xcframework`: still iOS 2.3.5.
3. `test/sdk_version_gate_test.dart`: the pinned-Android and vendored-iOS tests are skipped until steps 1 and 2.
4. `CHANGELOG.md`: check the draft against the final native release notes.

`tool/check_release.sh 2.3.6` fails while any of them remain.

## Release steps (after native iOS and Android 2.3.6 are published)

Run from the repo root, JDK 17, on Flutter 3.35.7 (the customer floor; see the
`sdk-release-mechanics-and-toolchain` notes for the side-by-side 3.35.7 worktree).

```bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home
export ANDROID_HOME="$HOME/Library/Android/sdk"

# 1. Re-vendor iOS from the PUBLISHED zip and pin Android 2.3.6 (one command).
curl -sSf --max-time 120 -o /tmp/VoqalSDK-2.3.6.zip \
  https://voqal-sdk-releases-eu.s3.eu-west-1.amazonaws.com/VoqalSDK-2.3.6.zip
shasum -a 256 /tmp/VoqalSDK-2.3.6.zip   # must equal the VoqalAI/voqal-ios 2.3.6 Package.swift checksum
tool/vendor_native.sh 2.3.6 --zip /tmp/VoqalSDK-2.3.6.zip

# 2. Unskip the two pinned-native gate tests: delete their `skip:` arguments in
#    test/sdk_version_gate_test.dart. Finish the CHANGELOG and delete its TODO line.

# 3. Test and build.
flutter analyze && flutter test
(cd example && flutter pub get && flutter test)
(cd example/ios && pod install)
rm -rf example/build/app/intermediates/flutter   # stale Dart kernel after a toolchain switch
(cd example && flutter build ios --simulator --no-codesign && flutter build apk --debug)
(cd example/android && ./gradlew :voqal_flutter:testDebugUnitTest)
# Gradle must resolve the PUBLISHED AAR: its sha256 must equal the maven one.
find ~/.gradle/caches/modules-2/files-2.1/ai.voqal/voqal-sdk/2.3.6 -name '*.aar' -exec shasum -a 256 {} \;
# Keep the 3.35.7-resolved example/pubspec.lock; `git checkout --` any 3.44 churn and the
# Podfile.lock integration_test drop from release builds.

# 4. Every guard: versions, no TODO(2.3.6), no mavenLocal(), iOS byte-for-byte from S3,
#    Android AAR public, and the engine's own gate on flutter-2.3.6/{ios,android}-2.3.6.
tool/check_release.sh 2.3.6

# 5. Commit, then tag (bare, no `v`), annotated. Publishing (push main + tag,
#    `gh release create`) is a separate, founder-approved step.
git add -A && git commit -m "2.3.6: bundle native iOS 2.3.6 and Android 2.3.6"
git tag -a 2.3.6 -m "voqal_flutter 2.3.6: Editorial answers, open-match and marketplace cards"
```

`tool/check_release.sh` uses `ENGINE_DIR` (default: the `engine-answer-format` worktree).
Point it at whichever engine checkout carries the 2.3.6 gates by then.

## Consumers

A drop-in over 2.3.5: `ref: 2.3.5` becomes `ref: 2.3.6`, then `flutter pub upgrade
voqal_flutter`. No Dart API change.
