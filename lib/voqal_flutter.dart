import 'src/voqal_booking.dart';
import 'src/voqal_config.dart';
import 'src/voqal_error.dart';
import 'src/voqal_flutter_version.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import 'src/voqal_image.dart';
import 'src/voqal_location.dart';
import 'voqal_flutter_platform_interface.dart';

export 'src/voqal_booking.dart';
export 'src/voqal_config.dart';
export 'src/voqal_error.dart';
export 'src/voqal_flutter_version.dart';
export 'src/voqal_forwarded_headers.dart';
export 'src/voqal_image.dart';
export 'src/voqal_location.dart';
export 'src/voqal_peek_button.dart';

/// Entry point for the Voqal voice assistant.
///
/// The native SDK is a self-contained shell: it presents its own full-screen
/// UI, performs all networking, and holds every secret. This class is a thin
/// façade over four platform calls — Flutter renders no Voqal UI.
///
/// ## Security
/// All cryptography lives in the native SDK. A hardware-bound P-256 device key
/// (iOS Secure Enclave / Android Keystore) signs every request with a
/// DPoP-style proof, and the engine-minted session token is held in memory
/// only. This wrapper never sees a private key, a session token, or a signing
/// secret — the only key it carries is the **publishable** `pk_live_…`, which
/// is public by design.
///
/// Credentials follow a **push model**: call [setCredentials] whenever the
/// host's auth token rotates. The token is cached natively and served
/// synchronously to the SDK; it is never persisted, logged, or returned to
/// Dart.
class Voqal {
  /// Creates a Voqal façade. Cheap to construct.
  Voqal();

  VoqalFlutterPlatform get _platform => VoqalFlutterPlatform.instance;

  /// Configures the SDK. Call once at app launch before [prewarm]/[present].
  ///
  /// A [VoqalConfig.headerIcon] is resolved to bytes here (it may read from the
  /// asset bundle) and sent alongside the config map as base64.
  Future<void> setup(VoqalConfig config) async {
    // Wire the live forwarded-header provider before the platform's setup runs, so
    // the setup call can capture and push the host's current headers immediately.
    _platform.forwardedHeaders = config.forwardedHeaders;
    final Map<String, Object?> map = config.toMap()
      ..['wrapperVersion'] = voqalFlutterVersion;
    final VoqalImage? icon = config.headerIcon;
    if (icon != null) {
      map['headerIconPngBase64'] = await icon.resolveBase64();
    }
    final VoqalImage? actionIcon = config.actionButtonIcon;
    if (config.actionButtonEnabled && actionIcon != null) {
      map['actionButtonIconPngBase64'] = await actionIcon.resolveBase64();
    }
    await _platform.setup(map);
  }

  /// Called when the user taps the native action button (enabled via
  /// [VoqalConfig.actionButtonEnabled]). Set this to navigate from your Flutter app
  /// — e.g. `Navigator.push(...)` to a checkout page. When the button's
  /// `actionButtonDismissOnTap` is true (the default), the native sheet has already
  /// been dismissed by the time this fires.
  ///
  /// Note: this handler is stored **process-globally** (all [Voqal] instances share it),
  /// so setting it twice replaces the previous handler. If you capture a `BuildContext`
  /// or `State` in the closure, clear it (`voqal.onActionButtonTapped = null`) in your
  /// widget's `dispose()` to avoid retaining a disposed subtree for the process lifetime.
  set onActionButtonTapped(void Function()? handler) =>
      _platform.onActionButtonTapped = handler;

  /// The current action-button tap handler, if any.
  void Function()? get onActionButtonTapped => _platform.onActionButtonTapped;

  /// Books a confirmed booking in your app (2.2.0). **Required** when
  /// [VoqalConfig.bookingMode] is [VoqalBookingMode.host]: called when the user
  /// taps Confirm on a booking card.
  ///
  /// Book it with your own API and return the outcome; Voqal reports it to the
  /// assistant so the conversation continues with it in context. In host mode
  /// Voqal never books it for you: returning null, or leaving this unset, is
  /// reported as a failed booking (`host_no_result`). A thrown error is reported
  /// as failed (`host_error`); no answer within
  /// [VoqalConfig.hostActionTimeoutSeconds] is reported as unknown
  /// (`host_timeout`), and the assistant asks the user to check their bookings.
  /// Voqal stops waiting at that point, but a Dart `Future` keeps running and its
  /// late result is ignored: send [VoqalBookingDetails.confirmId] as your booking
  /// API's idempotency key so a retry never books twice.
  ///
  /// Stored process-globally like [onActionButtonTapped]; clear it in
  /// `dispose()` if the closure captures widget state.
  set onBookingConfirmed(
    Future<VoqalBookingResult?> Function(VoqalBookingDetails details)? handler,
  ) => _platform.onBookingConfirmed = handler;

  /// The current booking handler, if any.
  Future<VoqalBookingResult?> Function(VoqalBookingDetails details)?
  get onBookingConfirmed => _platform.onBookingConfirmed;

  /// Called when the user taps the Add-funds card's button, shown when a
  /// booking needs more wallet balance. Open your wallet / top-up screen here.
  /// [amount] and [currency] are the shortfall, when known. With
  /// [VoqalConfig.dismissOnAddFunds] (the default) the assistant has already
  /// closed, so a screen you push stays in front.
  ///
  /// Stored process-globally like [onActionButtonTapped].
  set onAddFundsTapped(
    void Function(double? amount, String? currency)? handler,
  ) => _platform.onAddFundsTapped = handler;

  /// The current Add-funds tap handler, if any.
  void Function(double? amount, String? currency)? get onAddFundsTapped =>
      _platform.onAddFundsTapped;

  /// Called with a listing's id when the user taps a marketplace listing (2.3.7):
  /// a search result, one of the user's own listings, or the details card and
  /// its "Open" button. Open the listing in your app here, since contacting a
  /// seller happens there. While this is null, listing taps behave as before
  /// (the assistant shows the listing's details). With
  /// [VoqalConfig.dismissOnOpenInApp] (the default) the assistant has already
  /// closed. Read at each [present], so set it before presenting.
  ///
  /// Stored process-globally like [onActionButtonTapped].
  set onListingTapped(void Function(String listingId)? handler) =>
      _platform.onListingTapped = handler;

  /// The current listing tap handler, if any.
  void Function(String listingId)? get onListingTapped =>
      _platform.onListingTapped;

  /// Called with a match's id when the user taps "Open in app" under the
  /// receipt of a joined or created open match (2.3.7). The button is shown
  /// only while this is set and the receipt names a match. With
  /// [VoqalConfig.dismissOnOpenInApp] (the default) the assistant has already
  /// closed. Read at each [present], so set it before presenting. For a newly
  /// created match the id is currently the booking id that created it.
  ///
  /// Stored process-globally like [onActionButtonTapped].
  set onOpenMatchTapped(void Function(String matchId)? handler) =>
      _platform.onOpenMatchTapped = handler;

  /// The current open-match tap handler, if any.
  void Function(String matchId)? get onOpenMatchTapped =>
      _platform.onOpenMatchTapped;

  /// Called when the SDK reports an error (2.2.0). See [VoqalErrorType]:
  ///
  /// * [VoqalErrorType.outcomeReport]: your booking result could not be
  ///   reported to Voqal (e.g. the request failed, or the card expired). Your
  ///   booking may exist while the assistant doesn't know it, so reconcile it
  ///   by [VoqalError.confirmId] (the same id as [VoqalBookingDetails.confirmId]).
  /// * [VoqalErrorType.bookingHandler]: your [onBookingConfirmed] threw.
  /// * [VoqalErrorType.sdk]: any other SDK error, by type name only.
  ///
  /// Errors carry codes and ids only, never user data. Stored process-globally
  /// like [onActionButtonTapped]; a throwing handler is reported to
  /// `FlutterError.onError` and otherwise ignored.
  set onError(void Function(VoqalError error)? handler) =>
      _platform.onError = handler;

  /// The current error handler, if any.
  void Function(VoqalError error)? get onError => _platform.onError;

  /// Pushes the live auth [token] (and optional [metadataJson], a JSON string
  /// such as `{"country_code":"EGY","user_id":"123"}`) into the native cache.
  ///
  /// Call again on every rotation. Do not retain the token in Dart beyond this
  /// call — the native delegate is the single source of truth.
  Future<void> setCredentials(String token, {String? metadataJson}) =>
      _platform.setCredentials(token, metadataJson);

  /// Shares the user's [location] with the assistant, or stops sharing it when
  /// null.
  ///
  /// Voqal never asks for location permission: get the fix in your app and
  /// pass it here, again whenever you get a fresh one. It applies from the next
  /// turn, even with the assistant open, and is not stored on the device. An
  /// invalid location (see [VoqalLocation.isValid]) never throws: the native SDK
  /// clears the stored value, because a stale location is worse than none, and
  /// logs only the failing field's name.
  Future<void> setUserLocation(VoqalLocation? location) {
    _warnIfInvalid(location);
    return _platform.setUserLocation(location?.toMap());
  }

  /// Stops sharing a location, e.g. on sign-out or when permission is revoked.
  Future<void> clearUserLocation() => _platform.setUserLocation(null);

  /// Debug-only hint naming the field the native SDK will reject. Never throws,
  /// so debug and release behave the same; never prints the values.
  static void _warnIfInvalid(VoqalLocation? location) {
    assert(() {
      final String? field = location?.invalidField;
      if (field != null) {
        debugPrint('Voqal: setUserLocation rejected, invalid $field');
      }
      return true;
    }());
  }

  /// Opens the engine connection in the background so the first turn is fast.
  Future<void> prewarm() => _platform.prewarm();

  /// Presents the assistant over the current Flutter view. The SDK owns the UI.
  Future<void> present() => _platform.present();
}
