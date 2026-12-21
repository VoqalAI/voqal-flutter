#!/usr/bin/env bash
# Every guard a voqal_flutter release must pass before it is tagged. Changes nothing.
#
#   tool/check_release.sh <version>
#
# Env: ENGINE_DIR = a voqal-engine checkout whose client_version.py has the <version> gate
#      (default: the engine-answer-format worktree).
# Exits non-zero at the first failed guard.
set -euo pipefail

readonly PLUGIN_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
readonly ENGINE_DIR="${ENGINE_DIR:-/Users/yaseenahmed/Workspace/100 Million/voqal-worktrees/engine-answer-format}"
readonly S3_BASE="https://voqal-sdk-releases-eu.s3.eu-west-1.amazonaws.com"
readonly MAVEN_BASE="https://raw.githubusercontent.com/VoqalAI/voqal-android-maven/main/ai/voqal/voqal-sdk"
readonly DEVICE_BINARY="ios-arm64/VoqalSDK.framework/VoqalSDK"
readonly CURL_ARGS=(-sSf --max-time 120)

fail() { echo "check_release: FAIL: $*" >&2; exit 1; }
pass() { echo "check_release: ok   $*"; }
sha256_of() { shasum -a 256 "$1" | awk '{print $1}'; }

[ $# -eq 1 ] || fail "usage: $0 <version>"
readonly VERSION="$1"
cd "$PLUGIN_ROOT"

check_wrapper_version() {
  grep -Fxq "version: $VERSION" pubspec.yaml || fail "pubspec.yaml is not $VERSION"
  grep -Fxq "const String voqalFlutterVersion = '$VERSION';" lib/src/voqal_flutter_version.dart \
    || fail "voqalFlutterVersion is not $VERSION"
  grep -Fq "s.version          = '$VERSION'" ios/voqal_flutter.podspec || fail "the podspec is not $VERSION"
  grep -Fq "ref: $VERSION" README.md || fail "the README install ref is not $VERSION"
  grep -Fxq "## $VERSION" CHANGELOG.md || fail "CHANGELOG.md has no '## $VERSION' section"
  pass "wrapper version $VERSION everywhere"
}

check_no_markers() {
  local leftovers
  leftovers="$(git grep -n "TODO($VERSION)" -- . ":!RELEASE-$VERSION.md" || true)"
  [ -z "$leftovers" ] || fail "release TODOs remain:"$'\n'"$leftovers"
  ! grep -n "mavenLocal" android/build.gradle.kts example/android/build.gradle.kts || fail "mavenLocal() left in a Gradle file"
  pass "no TODO($VERSION) markers, no mavenLocal()"
}

check_ios_native() {
  # shellcheck source=native_ios_pin.env
  source tool/native_ios_pin.env
  [ "$IOS_NATIVE_VERSION" = "$VERSION" ] || fail "tool/native_ios_pin.env pins iOS $IOS_NATIVE_VERSION"
  [ "$(sha256_of "ios/Frameworks/VoqalSDK.xcframework/$DEVICE_BINARY")" = "$IOS_DEVICE_BINARY_SHA256" ] \
    || fail "the vendored iOS binary is not the one tool/native_ios_pin.env records; re-run tool/vendor_native.sh"
  local download_dir
  download_dir="$(mktemp -d)"
  curl "${CURL_ARGS[@]}" -o "$download_dir/sdk.zip" "$S3_BASE/VoqalSDK-$VERSION.zip" || fail "VoqalSDK-$VERSION.zip is not public on S3"
  [ "$(sha256_of "$download_dir/sdk.zip")" = "$IOS_ZIP_SHA256" ] || fail "the public VoqalSDK-$VERSION.zip is another build"
  unzip -q "$download_dir/sdk.zip" -d "$download_dir"
  cmp -s "$download_dir/VoqalSDK.xcframework/$DEVICE_BINARY" "ios/Frameworks/VoqalSDK.xcframework/$DEVICE_BINARY" \
    || fail "the vendored iOS binary differs from the published one"
  rm -rf "$download_dir"
  pass "iOS VoqalSDK $VERSION vendored byte-for-byte from S3"
}

check_android_native() {
  grep -Fxq "val voqalAndroidSdkVersion = \"$VERSION\"" android/build.gradle.kts \
    || fail "android/build.gradle.kts does not pin ai.voqal:voqal-sdk:$VERSION"
  curl "${CURL_ARGS[@]}" -o /dev/null "$MAVEN_BASE/$VERSION/voqal-sdk-$VERSION.aar" \
    || fail "ai.voqal:voqal-sdk:$VERSION is not on voqal-android-maven"
  pass "Android ai.voqal:voqal-sdk:$VERSION pinned and public"
}

check_engine_gate() {
  python3 tool/engine_gate.py --engine "$ENGINE_DIR" --floor "$VERSION" \
    --expect-pass "flutter-$VERSION/ios-$VERSION" \
    --expect-pass "flutter-$VERSION/android-$VERSION" \
    --expect-fail "flutter-$VERSION/ios-2.3.5" \
    || fail "the engine gate does not turn $VERSION features on for this wrapper"
  pass "engine gate clears flutter-$VERSION/{ios,android}-$VERSION"
}

check_wrapper_version
check_no_markers
check_ios_native
check_android_native
check_engine_gate
echo "check_release: all guards pass for $VERSION"
