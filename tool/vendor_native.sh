#!/usr/bin/env bash
# Point this plugin at a native Voqal SDK release, in one command.
#
#   tool/vendor_native.sh <version> --zip <VoqalSDK-<version>.zip>
#
# - Replaces ios/Frameworks/VoqalSDK.xcframework with the one in the zip (use the PUBLISHED S3 zip,
#   https://voqal-sdk-releases-eu.s3.eu-west-1.amazonaws.com/VoqalSDK-<version>.zip).
# - Rewrites tool/native_ios_pin.env with the version and the zip/device-binary sha256.
# - Sets `voqalAndroidSdkVersion` in android/build.gradle.kts to <version> and drops its TODO line.
#
# Publishes nothing and commits nothing. Then run tool/check_release.sh <version>.
set -euo pipefail

readonly PLUGIN_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
readonly VENDORED="$PLUGIN_ROOT/ios/Frameworks/VoqalSDK.xcframework"
readonly DEVICE_BINARY="ios-arm64/VoqalSDK.framework/VoqalSDK"
readonly PIN_FILE="$PLUGIN_ROOT/tool/native_ios_pin.env"
readonly GRADLE_FILE="$PLUGIN_ROOT/android/build.gradle.kts"

fail() { echo "vendor_native: $*" >&2; exit 1; }
sha256_of() { shasum -a 256 "$1" | awk '{print $1}'; }

[ $# -eq 3 ] && [ "$2" = "--zip" ] || fail "usage: $0 <version> --zip <VoqalSDK-<version>.zip>"
readonly VERSION="$1" ZIP="$3"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "version must look like 2.3.6, got '$VERSION'"
[ -f "$ZIP" ] || fail "zip not found: $ZIP"

vendor_ios() {
  local unpack_dir
  unpack_dir="$(mktemp -d)"
  unzip -q "$ZIP" -d "$unpack_dir"
  [ -f "$unpack_dir/VoqalSDK.xcframework/$DEVICE_BINARY" ] || fail "$ZIP has no VoqalSDK.xcframework at its root"
  rm -rf "$VENDORED"
  mv "$unpack_dir/VoqalSDK.xcframework" "$VENDORED"
  rm -rf "$unpack_dir"
}

write_ios_pin() {
  cat > "$PIN_FILE" <<PIN
# The native iOS VoqalSDK vendored under ios/Frameworks/VoqalSDK.xcframework.
# tool/vendor_native.sh rewrites this file; tool/check_release.sh checks the vendored binary against it.
IOS_NATIVE_VERSION=$VERSION
IOS_ZIP_SHA256=$(sha256_of "$ZIP")
IOS_DEVICE_BINARY_SHA256=$(sha256_of "$VENDORED/$DEVICE_BINARY")
PIN
}

pin_android() {
  grep -Eq '^val voqalAndroidSdkVersion = "[^"]+"$' "$GRADLE_FILE" || fail "no voqalAndroidSdkVersion line in $GRADLE_FILE"
  sed -i '' -E \
    -e "s/^val voqalAndroidSdkVersion = \"[^\"]+\"$/val voqalAndroidSdkVersion = \"$VERSION\"/" \
    -e '/^\/\/ TODO\([0-9.]+\): set to .* once ai\.voqal:voqal-sdk:.* is published/d' \
    "$GRADLE_FILE"
}

vendor_ios
write_ios_pin
pin_android
cat "$PIN_FILE"
grep -n "voqalAndroidSdkVersion" "$GRADLE_FILE"
echo "vendor_native: done. Next: (cd example/ios && pod install), then tool/check_release.sh $VERSION."
