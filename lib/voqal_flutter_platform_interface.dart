import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'src/voqal_booking.dart';
import 'src/voqal_error.dart';
import 'voqal_flutter_method_channel.dart';

/// The interface every `voqal_flutter` platform implementation conforms to.
///
/// The surface is intentionally **push-only**: there is no method that returns
/// the auth token, the engine session token, the device key, or any request
/// proof. The host pushes credentials down via [setCredentials]; the native
/// delegate caches and serves them synchronously. Nothing sensitive is ever
/// handed back to Dart.
abstract class VoqalFlutterPlatform extends PlatformInterface {
  /// Constructs a [VoqalFlutterPlatform].
  VoqalFlutterPlatform() : super(token: _token);

  static final Object _token = Object();

  static VoqalFlutterPlatform _instance = MethodChannelVoqalFlutter();

  /// The default instance to use (the method-channel implementation).
  static VoqalFlutterPlatform get instance => _instance;

  /// Platform-specific implementations set this with their own class.
  static set instance(VoqalFlutterPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Invoked when the user taps the native action button (see
  /// [VoqalConfig.actionButtonEnabled]). The host wires navigation here. Delivered
  /// from native over the method channel; null when the host hasn't set a handler.
  void Function()? onActionButtonTapped;

  /// Provider of the host's developer headers to forward to its own backend,
  /// wired from [VoqalConfig.forwardedHeaders] at [setup]. Read live before each
  /// turn-serving native call, its output filtered and pushed down. Null (the
  /// default) forwards nothing, so existing integrations are unaffected. Stored
  /// process-globally like [onActionButtonTapped].
  Map<String, String> Function()? forwardedHeaders;

  /// Books a confirmed booking in the host app when the config's `bookingMode` is
  /// `host`. Required in that mode: returning null (or leaving this unset) is
  /// reported by native as a failed booking (`host_no_result`). Stored process-globally like [onActionButtonTapped].
  Future<VoqalBookingResult?> Function(VoqalBookingDetails details)?
  onBookingConfirmed;

  /// Invoked when the user taps the Add-funds card's button, with the shortfall
  /// when known. Stored process-globally like [onActionButtonTapped].
  void Function(double? amount, String? currency)? onAddFundsTapped;

  /// Invoked with a listing's id when the user taps a marketplace listing.
  /// Native opts in to listing taps only while this is set, at each `present`.
  /// Stored process-globally like [onActionButtonTapped].
  void Function(String listingId)? onListingTapped;

  /// Invoked with a match's id when the user taps "Open in app" under a joined
  /// or created open match. Native shows that button only while this is set, at
  /// each `present`. Stored process-globally like [onActionButtonTapped].
  void Function(String matchId)? onOpenMatchTapped;

  /// Invoked for SDK errors, failed outcome reports, and booking-handler throws.
  /// Stored process-globally like [onActionButtonTapped].
  void Function(VoqalError error)? onError;

  /// Configures the SDK once at launch. [config] is a primitives-only map.
  Future<void> setup(Map<String, Object?> config) {
    throw UnimplementedError('setup() has not been implemented.');
  }

  /// Pushes the live auth [token] (+ optional [metadataJson]) into the native
  /// cache. The native delegate serves it synchronously on every request.
  Future<void> setCredentials(String token, String? metadataJson) {
    throw UnimplementedError('setCredentials() has not been implemented.');
  }

  /// Pushes the filtered forwarded [headers] into the native cache. The native
  /// delegate serves them on every turn-serving request and the native SDK adds
  /// the `X-Voqal-Forward-` prefix once. Keys are the developer's own names, as
  /// produced by [VoqalForwardedHeaders.filtered].
  Future<void> setForwardedHeaders(Map<String, String> headers) {
    throw UnimplementedError('setForwardedHeaders() has not been implemented.');
  }

  /// Pushes the user's location (a `VoqalLocation.toMap()` map) to the native
  /// SDK, or clears it when [location] is null. The native SDK validates it.
  Future<void> setUserLocation(Map<String, Object?>? location) {
    throw UnimplementedError('setUserLocation() has not been implemented.');
  }

  /// Warms the engine connection in the background.
  Future<void> prewarm() {
    throw UnimplementedError('prewarm() has not been implemented.');
  }

  /// Presents the assistant. The native SDK owns the entire UI.
  Future<void> present() {
    throw UnimplementedError('present() has not been implemented.');
  }
}
