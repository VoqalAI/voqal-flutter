#!/usr/bin/env bash
# Re-vendor the native Voqal SDK 2.3.0 into this plugin, in one command.
#
#   tool/vendor_2_3_0.sh                 # build iOS from source, publish Android to ~/.m2
#   tool/vendor_2_3_0.sh --zip <path>    # vendor a prebuilt VoqalSDK-2.3.0.zip instead
#                                        # (use the published S3 zip at release time)
#   tool/vendor_2_3_0.sh --skip-android  # iOS only
#
# Env overrides: IOS_SRC, ANDROID_SRC, BUILD_DIR, JAVA_HOME.
# Builds go to BUILD_DIR (outside every checkout), so no source repo is dirtied.
set -euo pipefail

readonly VERSION="2.3.0"
readonly WORKTREES="/Users/yaseenahmed/Workspace/100 Million/voqal-worktrees"
readonly PLUGIN_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
readonly VENDORED="$PLUGIN_ROOT/ios/Frameworks/VoqalSDK.xcframework"

IOS_SRC="${IOS_SRC:-$WORKTREES/ios-question-widget}"
ANDROID_SRC="${ANDROID_SRC:-$WORKTREES/android-question-widget}"
BUILD_DIR="${BUILD_DIR:-${TMPDIR:-/tmp}/voqal-sdk-$VERSION-build}"
JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home}"
export JAVA_HOME

prebuilt_zip=""
should_build_android=1
while [ $# -gt 0 ]; do
  case "$1" in
    --zip) prebuilt_zip="${2:?--zip needs a path to VoqalSDK-$VERSION.zip}"; shift 2 ;;
    --skip-android) should_build_android=0; shift ;;
    *) echo "unknown argument: $1 (see the header of $0)" >&2; exit 2 ;;
  esac
done

fail() { echo "vendor: $*" >&2; exit 1; }

require_ios_version() {
  grep -q "static let version = \"$VERSION\"" "$IOS_SRC/VoqalSDK/Constants.swift" \
    || fail "$IOS_SRC is not SDKConstants.version $VERSION"
}

archive_ios_slice() {
  local sdk="$1" name="$2"
  xcodebuild archive -project "$IOS_SRC/VoqalSDK.xcodeproj" -scheme VoqalSDK \
    -configuration Release -sdk "$sdk" -archivePath "$BUILD_DIR/VoqalSDK-$name.xcarchive" \
    -derivedDataPath "$BUILD_DIR/DerivedData" \
    CODE_SIGNING_ALLOWED=NO SKIP_INSTALL=NO BUILD_LIBRARY_FOR_DISTRIBUTION=YES -quiet
}

build_ios_zip() {
  require_ios_version
  mkdir -p "$BUILD_DIR"
  # Only this script's own outputs: BUILD_DIR may be a shared scratch folder.
  rm -rf "$BUILD_DIR"/VoqalSDK-*.xcarchive "$BUILD_DIR/VoqalSDK.xcframework" "$BUILD_DIR/VoqalSDK-$VERSION.zip"
  archive_ios_slice iphoneos iphoneos
  archive_ios_slice iphonesimulator simulator
  local frameworks="Products/Library/Frameworks"
  xcodebuild -create-xcframework \
    -framework "$BUILD_DIR/VoqalSDK-iphoneos.xcarchive/$frameworks/Release-iphoneos/VoqalSDK.framework" \
    -framework "$BUILD_DIR/VoqalSDK-simulator.xcarchive/$frameworks/Release-iphonesimulator/VoqalSDK.framework" \
    -output "$BUILD_DIR/VoqalSDK.xcframework"
  (cd "$BUILD_DIR" && zip -qry "VoqalSDK-$VERSION.zip" VoqalSDK.xcframework)
  echo "ios source: $(git -C "$IOS_SRC" rev-parse HEAD) ($(git -C "$IOS_SRC" status --porcelain | wc -l | tr -d ' ') uncommitted paths)"
  prebuilt_zip="$BUILD_DIR/VoqalSDK-$VERSION.zip"
}

vendor_ios_zip() {
  [ -f "$prebuilt_zip" ] || fail "zip not found: $prebuilt_zip"
  local unpack_dir
  unpack_dir="$(mktemp -d)"
  unzip -q "$prebuilt_zip" -d "$unpack_dir"
  [ -d "$unpack_dir/VoqalSDK.xcframework" ] || fail "$prebuilt_zip has no VoqalSDK.xcframework at its root"
  rm -rf "$VENDORED"
  mv "$unpack_dir/VoqalSDK.xcframework" "$VENDORED"
  rm -rf "$unpack_dir"
  echo "ios zip: $prebuilt_zip"
  echo "ios zip sha256 (Package.swift checksum): $(shasum -a 256 "$prebuilt_zip" | awk '{print $1}')"
  echo "ios device binary sha256: $(shasum -a 256 "$VENDORED/ios-arm64/VoqalSDK.framework/VoqalSDK" | awk '{print $1}')"
}

publish_android_to_maven_local() {
  grep -q "val sdkVersion = \"$VERSION\"" "$ANDROID_SRC/voqal-sdk/build.gradle.kts" \
    || fail "$ANDROID_SRC is not sdkVersion $VERSION"
  (cd "$ANDROID_SRC" && ./gradlew -q :voqal-sdk:publishReleasePublicationToMavenLocal)
  local aar="$HOME/.m2/repository/ai/voqal/voqal-sdk/$VERSION/voqal-sdk-$VERSION.aar"
  [ -f "$aar" ] || fail "publish finished but $aar is missing"
  echo "android source: $(git -C "$ANDROID_SRC" rev-parse HEAD) ($(git -C "$ANDROID_SRC" status --porcelain | wc -l | tr -d ' ') uncommitted paths)"
  echo "android aar sha256 (~/.m2): $(shasum -a 256 "$aar" | awk '{print $1}')"
}

[ -n "$prebuilt_zip" ] || build_ios_zip
vendor_ios_zip
[ "$should_build_android" = 1 ] && publish_android_to_maven_local
echo "vendor: done. Now: (cd example/ios && pod install), then rebuild the example."
