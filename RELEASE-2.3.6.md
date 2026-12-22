# voqal_flutter 2.3.6 release checklist

Branch `release/2.3.6-prep`, cut from `main` = tag `2.3.5` (`05ab654`). Nothing here is
pushed or tagged yet.

2.3.6 adds Editorial answer text, open-match cards and marketplace cards. All of it is
drawn by the native SDKs, so this plugin only has to bundle native iOS and Android 2.3.6,
report the right version, and pass through one new setting (`allowedLinkSchemes`) on both platforms.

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
- `CHANGELOG.md` 2.3.6 is final, checked against the native iOS and Android 2.3.6 release
  notes.
- **New API: `VoqalConfig.allowedLinkSchemes`**, the pass-through for iOS 2.3.6's
  `VoqalSDKConfiguration.allowedLinkSchemes` and Android 2.3.6's
  `VoqalConfiguration.allowedLinkSchemes` (same name and rule). Dart sends it as a sorted
  list, only when it is not empty; both bridges map it. Tests:
  `test/voqal_link_schemes_test.dart` (Dart), `ConfigurationMappingTests` in
  `example/ios/RunnerTests` (Swift) and `LinkSchemesBridgeTest` (Kotlin).
  **The Android bridge on this branch does not compile against Android 2.3.5** (the
  property is new in 2.3.6), so the `voqalAndroidSdkVersion` bump is required before any
  Android build. It was tested against the local 2.3.6 scratch maven (see below).
  **The iOS bridge on this branch does not compile against the vendored 2.3.5
  xcframework** (the property is new in 2.3.6), so re-vendoring is required before any iOS
  build.
- `tool/check_release.sh` defaults `ENGINE_DIR` to the final engine,
  `voqal-worktrees/engine-release-236`.

## Pre-publish proof (2026-12-22, against the LOCAL native 2.3.6 builds)

On a scratch copy of this branch, after `tool/vendor_native.sh 2.3.6 --zip` on the local
`voqal-release-236/ios/VoqalSDK-2.3.6.zip`, with Gradle pointed at the local
`voqal-release-236/android/m2` and both pinned-native gate tests unskipped (Flutter 3.44.4,
JDK 17):

| Check | Result |
|---|---|
| `flutter analyze` | no issues |
| `flutter test` (plugin) | 183 passed, 0 skipped |
| `flutter test` (example) | 1 passed |
| `pod install` + `flutter build ios --simulator --debug --no-codesign` | built; the app's VoqalSDK is byte-identical to the vendored 2.3.6 simulator slice |
| Swift `RunnerTests` (`xcodebuild test`, temporary hidden simulator, deleted after) | 17 passed |
| `flutter build apk --debug` | built; resolved `ai.voqal:voqal-sdk:2.3.6`; the dex has 2.3.6-only classes (`ListingCompare`) |
| `./gradlew :voqal_flutter:testDebugUnitTest` | 33 passed |
| `tool/engine_gate.py` on `engine-release-236` | passes `flutter-2.3.6/{ios,android}-2.3.6`; `flutter-2.3.6/{ios,android}-2.3.5` and `flutter-2.3.5/ios-2.3.6` stay below the floor |

Not yet re-run on Flutter 3.35.7 (the customer floor); step 3 below does that.

## Testing the Android bridge before 2.3.6 is published

The bridge needs Android 2.3.6, which is only in the local scratch maven
(`voqal-release-236/android/m2`). A Gradle init script points the plugin project there
without touching the committed pin:

```groovy
// scratch-maven.init.gradle (not committed)
def scratch = new File("/Users/yaseenahmed/Workspace/100 Million/voqal-release-236/android/m2").toURI()
gradle.beforeProject { project ->
    if (project.name != "voqal_flutter") return
    project.repositories.maven { url = scratch }
    project.configurations.configureEach {
        resolutionStrategy.eachDependency { d ->
            if (d.requested.group == "ai.voqal" && d.requested.name == "voqal-sdk") d.useVersion("2.3.6")
        }
    }
}
```

`cd example/android && ./gradlew --init-script scratch-maven.init.gradle :voqal_flutter:testDebugUnitTest`
gave 37 tests, 0 failures, with `ai.voqal:voqal-sdk:2.3.5 -> 2.3.6` (run on Flutter 3.44.4, not
yet on the 3.35.7 floor). `flutter test` gave 181 passed, 2 skipped (the pin gates below).

## Remaining TODOs (all marked `TODO(2.3.6)`; `git grep -n "TODO(2.3.6)"`)

They need the published artifacts, so they stay until publish:

1. `android/build.gradle.kts`: `voqalAndroidSdkVersion` is still `2.3.5`.
2. `tool/native_ios_pin.env` and `ios/Frameworks/VoqalSDK.xcframework`: still iOS 2.3.5.
3. `test/sdk_version_gate_test.dart`: the pinned-Android and vendored-iOS tests are skipped
   until steps 1 and 2.

`tool/check_release.sh 2.3.6` fails while any of them remain.

## Release steps (after native iOS and Android 2.3.6 are published)

Expected native artifacts (from the local release builds; confirm against what was published):

- **iOS** `VoqalSDK-2.3.6.zip`, 6,637,657 bytes, sha256 / SPM checksum
  `289ca4c6c20efe09cbe5f614942a479a368de45ea224bf101d75035a80c8d601`, device binary sha256
  `75037619df983f80163797669791639f236929f64d45cbd2e4a30ea3310024fe`. This holds only if the
  published zip is byte-identical to the local build. If its checksum differs, it was rebuilt:
  stop and use the checksum in VoqalAI/voqal-ios 2.3.6 `Package.swift` instead.
- **Android** `ai.voqal:voqal-sdk:2.3.6` from
  `https://raw.githubusercontent.com/VoqalAI/voqal-android-maven/main`. The local AAR's sha256
  is `2764ad761be34cf64f547d5c24a0470f5ca6af73843f714aa4293f41e07d6e9b`. The Android kit rebuilds
  at publish time, so match the published `voqal-sdk-2.3.6.aar.sha256` rather than this one.

Run from the repo root, with JDK 17 and Flutter 3.35.7 (the customer floor; see the
`sdk-release-mechanics-and-toolchain` notes for the side-by-side 3.35.7 worktree).

```bash
export JAVA_HOME=/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home
export ANDROID_HOME="$HOME/Library/Android/sdk"
export LANG=en_US.UTF-8   # pod install crashes under Ruby 4 without a UTF-8 locale
MAVEN=https://raw.githubusercontent.com/VoqalAI/voqal-android-maven/main/ai/voqal/voqal-sdk/2.3.6

# 1. Both natives are public and are the builds we expect.
curl -sSf --max-time 120 -o /tmp/VoqalSDK-2.3.6.zip \
  https://voqal-sdk-releases-eu.s3.eu-west-1.amazonaws.com/VoqalSDK-2.3.6.zip
shasum -a 256 /tmp/VoqalSDK-2.3.6.zip   # expect 289ca4c6c20efe09cbe5f614942a479a368de45ea224bf101d75035a80c8d601
curl -sSf --max-time 60 "$MAVEN/voqal-sdk-2.3.6.aar.sha256"              # note it for step 3
curl -sSf --max-time 120 "$MAVEN/voqal-sdk-2.3.6.aar" | shasum -a 256   # must equal that

# 2. Re-vendor iOS from the PUBLISHED zip and pin Android 2.3.6 (one command; removes both pin TODOs).
tool/vendor_native.sh 2.3.6 --zip /tmp/VoqalSDK-2.3.6.zip
#    Then delete the two `skip:` arguments (and their TODO strings) in test/sdk_version_gate_test.dart.
git grep -n "TODO(2.3.6)" -- . ':!RELEASE-2.3.6.md'   # must print nothing

# 3. Test and build.
flutter analyze && flutter test
(cd example && flutter pub get && flutter test)
(cd example/ios && pod install)
rm -rf example/build/app/intermediates/flutter   # stale Dart kernel after a toolchain switch
(cd example && flutter build ios --simulator --debug --no-codesign && flutter build apk --debug)
(cd example/android && ./gradlew :voqal_flutter:testDebugUnitTest)
#    Swift RunnerTests on a temporary hidden simulator (never open Simulator.app):
UDID=$(xcrun simctl create voqal-flutter-236 "iPhone 17" com.apple.CoreSimulator.SimRuntime.iOS-26-4)
(cd example/ios && xcodebuild test -workspace Runner.xcworkspace -scheme Runner -destination "id=$UDID")
xcrun simctl delete "$UDID"
#    Gradle must have resolved the PUBLISHED AAR: its sha256 must equal step 1's.
find ~/.gradle/caches/modules-2/files-2.1/ai.voqal/voqal-sdk/2.3.6 -name '*.aar' -exec shasum -a 256 {} \;
#    Keep the 3.35.7-resolved example/pubspec.lock; `git checkout --` any 3.44 churn and the
#    Podfile.lock integration_test drop from release builds.

# 4. Every guard: versions, no TODO(2.3.6), no mavenLocal(), iOS byte-for-byte from S3,
#    Android AAR public, and the engine's own gate on flutter-2.3.6/{ios,android}-2.3.6.
tool/check_release.sh 2.3.6   # ENGINE_DIR defaults to voqal-worktrees/engine-release-236

# 5. Commit, then tag (bare, no `v`), annotated. Publishing (push main + tag,
#    `gh release create`) is a separate, founder-approved step.
git add -A && git commit -m "2.3.6: bundle native iOS 2.3.6 and Android 2.3.6"
git tag -a 2.3.6 -m "voqal_flutter 2.3.6: Editorial answers, open-match and marketplace cards"
```

## Consumers

A drop-in over 2.3.5: `ref: 2.3.5` becomes `ref: 2.3.6`, then `flutter pub upgrade
voqal_flutter`. One optional, additive config field (`allowedLinkSchemes`); nothing existing
changes.
