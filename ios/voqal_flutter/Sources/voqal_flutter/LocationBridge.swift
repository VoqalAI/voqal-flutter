import Foundation
import VoqalSDK

/// Maps the Dart `VoqalLocation.toMap()` channel map to the native `VoqalLocation`.
///
/// Converts types only; every rule (bounds, lengths, reference keys) is the native SDK's,
/// applied when the result reaches `VoqalSDKManager.shared.setUserLocation(_:)`.
enum LocationBridge {

  /// The location in `arguments`, or nil when there is none or it lacks numeric coordinates.
  /// A malformed optional field is dropped rather than failing the whole map.
  static func location(from arguments: Any?) -> VoqalLocation? {
    guard let map = arguments as? [String: Any],
      let latitude = (map["latitude"] as? NSNumber)?.doubleValue,
      let longitude = (map["longitude"] as? NSNumber)?.doubleValue
    else { return nil }
    return VoqalLocation(
      latitude: latitude,
      longitude: longitude,
      accuracyMeters: (map["accuracyMeters"] as? NSNumber)?.doubleValue,
      label: map["label"] as? String,
      address: map["address"] as? String,
      references: map["references"] as? [String: String] ?? [:],
      capturedAt: (map["capturedAtMillis"] as? NSNumber).map {
        Date(timeIntervalSince1970: $0.doubleValue / millisecondsPerSecond)
      })
  }

  private static let millisecondsPerSecond = 1000.0
}
