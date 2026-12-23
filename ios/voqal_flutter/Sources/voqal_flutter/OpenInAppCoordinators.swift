import Flutter
import UIKit
import VoqalSDK

/// Which open-in-app handlers Dart set, as sent with `present`. Anything missing
/// or malformed means not set.
struct OpenInAppHandlers: Equatable {
  let hasListing: Bool
  let hasOpenMatch: Bool

  init(hasListing: Bool, hasOpenMatch: Bool) {
    self.hasListing = hasListing
    self.hasOpenMatch = hasOpenMatch
  }

  init(arguments: Any?) {
    let map = arguments as? [String: Any]
    hasListing = map?["hasListingHandler"] as? Bool == true
    hasOpenMatch = map?["hasOpenMatchHandler"] as? Bool == true
  }
}

/// Forwards an open-in-app tap to Dart with the id the SDK handed over.
enum OpenInAppForwarder {
  static let listingMethod = "onListingTapped"
  static let openMatchMethod = "onOpenMatchTapped"

  @MainActor
  static func send(_ method: String, id: String) {
    VoqalFlutterPlugin.channel?.invokeMethod(method, arguments: ["id": id])
  }
}

extension VoqalFlutterPlugin {
  /// The SDK decides from conformance alone (a listing handler changes what a
  /// listing tap does; a match handler shows "Open in app"), so the delegate
  /// adopts only the handlers Dart set. One instance per combination, kept for
  /// the process like the base coordinator.
  private static let listingCoordinator = ListingCoordinator()
  private static let openMatchCoordinator = OpenMatchCoordinator()
  private static let fullCoordinator = ListingAndOpenMatchCoordinator()

  static func presentingCoordinator(for handlers: OpenInAppHandlers) -> Coordinator {
    switch (handlers.hasListing, handlers.hasOpenMatch) {
    case (true, true): return fullCoordinator
    case (true, false): return listingCoordinator
    case (false, true): return openMatchCoordinator
    case (false, false): return coordinator
    }
  }

  final class ListingCoordinator: Coordinator, VoqalListingHandler {
    @MainActor func voqalDidTapListing(id: String) {
      OpenInAppForwarder.send(OpenInAppForwarder.listingMethod, id: id)
    }
  }

  final class OpenMatchCoordinator: Coordinator, VoqalOpenMatchHandler {
    @MainActor func voqalDidTapOpenMatch(id: String) {
      OpenInAppForwarder.send(OpenInAppForwarder.openMatchMethod, id: id)
    }
  }

  final class ListingAndOpenMatchCoordinator: Coordinator, VoqalListingHandler, VoqalOpenMatchHandler {
    @MainActor func voqalDidTapListing(id: String) {
      OpenInAppForwarder.send(OpenInAppForwarder.listingMethod, id: id)
    }

    @MainActor func voqalDidTapOpenMatch(id: String) {
      OpenInAppForwarder.send(OpenInAppForwarder.openMatchMethod, id: id)
    }
  }
}
