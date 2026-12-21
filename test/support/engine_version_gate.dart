/// A copy of the engine's version gate (`_clears_floor` in voqal-engine's
/// `client_version.py`), so these tests can prove the header this plugin makes
/// the native SDKs send turns the 2.3.6 features on.
///
/// `tool/check_release.sh` runs the engine's own Python against the same
/// strings before a tag; this copy only keeps `flutter test` self-contained.
library;

/// The first SDK version whose clients draw Editorial answer text, open-match
/// and marketplace widgets (`RICH_TEXT_MIN_VERSION` in the engine).
const List<int> features236Floor = <int>[2, 3, 6];

// A version, then optionally a pre-release tag. The hyphen BEFORE a version
// ("flutter-2.3.6") is a wrapper's name, not a pre-release.
final RegExp _versionNumber = RegExp(
  r'(\d+)\.(\d+)(?:\.(\d+))?'
  r'(-(?:alpha|beta|rc|pre|preview|dev|snapshot|internal|canary|nightly)[\w.]*)?',
  caseSensitive: false,
);

/// The `X-Voqal-SDK-Version` value a native SDK sends under this wrapper,
/// as `VoqalClientIdentity` (iOS) and `VoqalVersionHeaders` (Android) build it.
String wrapperHeader(
  String wrapperVersion,
  String nativePlatform,
  String nativeVersion,
) => 'flutter-$wrapperVersion/$nativePlatform-$nativeVersion';

/// True when EVERY version [sdkVersion] names is at or above [floor].
bool clearsFloor(String sdkVersion, List<int> floor) {
  final List<List<int>> versions = _versionNumber
      .allMatches(sdkVersion)
      .map(
        (RegExpMatch match) => <int>[
          int.parse(match.group(1)!),
          int.parse(match.group(2)!),
          int.parse(match.group(3) ?? '0'),
          // A pre-release sorts below its release.
          if (match.group(4) == null) 1 else 0,
        ],
      )
      .toList();
  final List<int> floorWithRelease = <int>[...floor, 1];
  return versions.isNotEmpty &&
      versions.every(
        (List<int> version) => _compare(version, floorWithRelease) >= 0,
      );
}

int _compare(List<int> left, List<int> right) {
  for (int index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return left[index].compareTo(right[index]);
  }
  return 0;
}
