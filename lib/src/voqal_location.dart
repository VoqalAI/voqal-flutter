/// The user's location, shared by the host app so the assistant can answer
/// "near me" questions without asking for an area.
library;

/// A location captured by YOUR app and handed to Voqal.
///
/// Voqal never asks for location permission and never reads the device
/// location: your app owns the permission prompt and the fix, then passes it
/// via [VoqalConfig.userLocation] or `Voqal.setUserLocation`.
///
/// The native SDK validates it. A location that breaks any rule below is
/// invalid as a whole and is dropped rather than sent; check [isValid] first if
/// you want to know.
class VoqalLocation {
  /// Creates an immutable location. Only [latitude] and [longitude] are required.
  const VoqalLocation({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
    this.label,
    this.address,
    this.references = const <String, String>{},
    this.capturedAt,
  });

  /// Degrees, finite, within -90..90.
  final double latitude;

  /// Degrees, finite, within -180..180. A pair that rounds to (0, 0) at 5 dp
  /// is rejected as an unset default.
  final double longitude;

  /// Horizontal accuracy radius in meters: finite and >= 0, or null.
  final double? accuracyMeters;

  /// A coarse human place such as `'New Cairo, Cairo'`: 1-120 characters after
  /// trimming. Blank counts as null.
  final String? label;

  /// A street address: 1-300 characters after trimming. Blank counts as null.
  final String? address;

  /// Place ids from other systems (`what3words`, `google_place_id`,
  /// `plus_code`, ...). At most 8 entries; keys match `^[a-z0-9_]{1,40}$`;
  /// values are trimmed and up to 200 characters. An entry with a blank value
  /// is dropped, not rejected, but its key must still be valid.
  final Map<String, String> references;

  /// When the fix was taken. Sent as ISO-8601 UTC to the second.
  final DateTime? capturedAt;

  static const double _wireScale = 1e5;
  static const double _maxLatitude = 90;
  static const double _maxLongitude = 180;
  static const int _maxLabelChars = 120;
  static const int _maxAddressChars = 300;
  static const int _maxReferences = 8;
  static const int _maxReferenceValueChars = 200;
  static final RegExp _referenceKey = RegExp(r'^[a-z0-9_]{1,40}$');

  /// True when every field follows its rule, so the native SDK will send it.
  bool get isValid => invalidField == null;

  /// The name of the first field that breaks its rule, or null when valid.
  /// Names only, never values, so it is safe to log.
  String? get invalidField {
    if (!_isCoordinate(latitude, _maxLatitude)) return 'latitude';
    if (!_isCoordinate(longitude, _maxLongitude)) return 'longitude';
    // (0, 0) is an unset default, judged on the 5 dp values the SDK sends.
    if (_roundsToZero(latitude) && _roundsToZero(longitude)) return 'longitude';
    final double? accuracy = accuracyMeters;
    if (accuracy != null && !(accuracy.isFinite && accuracy >= 0)) {
      return 'accuracyMeters';
    }
    if (!_fits(label, _maxLabelChars)) return 'label';
    if (!_fits(address, _maxAddressChars)) return 'address';
    if (!_areReferences(references)) return 'references';
    return null;
  }

  /// Serializes to a primitives-only map for the method channel, omitting null
  /// fields. [capturedAt] crosses as `capturedAtMillis` (UTC epoch ms) so the
  /// native bridges never parse a date string. Values are passed as given; the
  /// native SDK trims, rounds and validates.
  Map<String, Object?> toMap() => <String, Object?>{
    'latitude': latitude,
    'longitude': longitude,
    if (accuracyMeters != null) 'accuracyMeters': accuracyMeters,
    if (label != null) 'label': label,
    if (address != null) 'address': address,
    if (references.isNotEmpty)
      'references': Map<String, String>.unmodifiable(references),
    if (capturedAt != null)
      'capturedAtMillis': capturedAt!.toUtc().millisecondsSinceEpoch,
  };

  static bool _isCoordinate(double value, double bound) =>
      value.isFinite && value >= -bound && value <= bound;

  // Lengths count Unicode code points (runes), as the engine's Python `len`
  // and the native SDKs do, so an emoji counts once.
  static bool _fits(String? text, int maxChars) {
    final String? trimmed = text?.trim();
    return trimmed == null ||
        trimmed.isEmpty ||
        trimmed.runes.length <= maxChars;
  }

  // A bad key fails even when its value is blank. Values are trimmed; a blank
  // one is dropped, and the 8-entry cap counts what is left.
  static bool _areReferences(Map<String, String> references) {
    if (!references.keys.every(_referenceKey.hasMatch)) return false;
    final List<String> kept = references.values
        .map((String value) => value.trim())
        .where((String value) => value.isNotEmpty)
        .toList();
    return kept.length <= _maxReferences &&
        kept.every(
          (String value) => value.runes.length <= _maxReferenceValueChars,
        );
  }

  // Dart's round() rounds half away from zero, like the native SDKs.
  static bool _roundsToZero(double value) => (value * _wireScale).round() == 0;

  @override
  bool operator ==(Object other) =>
      other is VoqalLocation &&
      other.latitude == latitude &&
      other.longitude == longitude &&
      other.accuracyMeters == accuracyMeters &&
      other.label == label &&
      other.address == address &&
      other.capturedAt == capturedAt &&
      _sameReferences(other.references, references);

  @override
  int get hashCode => Object.hash(
    latitude,
    longitude,
    accuracyMeters,
    label,
    address,
    capturedAt,
    Object.hashAllUnordered(
      references.entries.map(
        (MapEntry<String, String> e) => '${e.key}=${e.value}',
      ),
    ),
  );

  static bool _sameReferences(Map<String, String> a, Map<String, String> b) =>
      a.length == b.length &&
      a.entries.every((MapEntry<String, String> e) => b[e.key] == e.value);
}
