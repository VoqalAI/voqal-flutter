/// Immutable value types for configuring the Voqal SDK.
///
/// Every type serializes to a primitives-only map via [toMap] so it can cross
/// the Flutter method channel and be reconstructed by the native bridges. No
/// type here ever carries the end-user auth token — credentials are pushed
/// separately through `Voqal.setCredentials` and held in a native cache only.
library;

import 'voqal_booking.dart';
import 'voqal_image.dart';
import 'voqal_location.dart';

/// Requested color scheme for the assistant surface.
enum VoqalAppearance {
  /// Always light.
  light,

  /// Always dark.
  dark,

  /// Follows the system setting at present-time.
  auto;

  /// The wire value the native bridges expect (`light` | `dark` | `auto`).
  String get wireValue => name;
}

/// How the assistant surface is presented over the host app.
enum VoqalPresentationStyle {
  /// A slide-up sheet (near-full height) the user can swipe down to dismiss.
  /// This is the default.
  sheet,

  /// A full, edge-to-edge app screen — no swipe-down-to-dismiss; the user
  /// dismisses via the close button. Behaves like a dedicated app page.
  fullScreen;

  /// The wire value the native bridges expect (`sheet` | `fullScreen`).
  String get wireValue => name;
}

/// Visual theme tokens. A small set reskins the entire surface and every widget;
/// the native SDK derives the full scale (surfaces, hairlines, text) from these.
class VoqalTheme {
  /// Creates an immutable theme.
  const VoqalTheme({
    this.accent = defaultAccent,
    this.accent2,
    this.appearance = VoqalAppearance.auto,
    this.fontName,
    this.radius,
  });

  /// Default accent used when a host supplies none (`#2d5bff`).
  static const String defaultAccent = '#2d5bff';

  /// Primary brand color as a hex string. Drives the orb, highlights, primary buttons.
  final String accent;

  /// Optional gradient-pair end as a hex string. Falls back to [accent] when null.
  final String? accent2;

  /// Light, dark, or system-driven appearance.
  final VoqalAppearance appearance;

  /// Optional display font family name (iOS only). Null uses the native default.
  final String? fontName;

  /// Base corner radius for cards and the sheet. Null uses the native default.
  final double? radius;

  /// Serializes to a primitives-only map, omitting null fields.
  Map<String, Object?> toMap() => <String, Object?>{
    'accent': accent,
    if (accent2 != null) 'accent2': accent2,
    'appearance': appearance.wireValue,
    if (fontName != null) 'fontName': fontName,
    if (radius != null) 'radius': radius,
  };
}

/// Opening-glance customization shown the instant the sheet opens.
class VoqalHome {
  /// Creates an immutable home configuration.
  const VoqalHome({
    this.userName,
    this.pinnedCTAs = const <String>[],
    this.showAgentGlance = true,
  });

  /// Optional display name used in the greeting. Null renders a greeting only.
  final String? userName;

  /// Quick-action prompts rendered as tappable chips, before the agent's suggestions.
  final List<String> pinnedCTAs;

  /// Whether to render the agent-authored glance widgets.
  final bool showAgentGlance;

  /// Serializes to a primitives-only map, omitting null fields.
  Map<String, Object?> toMap() => <String, Object?>{
    if (userName != null) 'userName': userName,
    'pinnedCTAs': List<String>.unmodifiable(pinnedCTAs),
    'showAgentGlance': showAgentGlance,
  };
}

/// Off-device diagnostics options (errors, traces, breadcrumbs).
///
/// Forwarded into the native config on both platforms, where a Sentry bridge
/// maps SDK diagnostics onto Sentry. Default-on with the baked Voqal DSN and
/// PII scrubbing; set [enabled] to `false` to opt out, or [dsn] to report into
/// your own Sentry project.
class VoqalObservability {
  /// Creates immutable observability options.
  const VoqalObservability({
    this.dsn,
    this.enabled = true,
    this.scrubPII = true,
    this.tracesSampleRate = 1.0,
    this.environment,
  });

  /// Optional Sentry DSN override. Null uses the native baked default.
  final String? dsn;

  /// Whether off-device reporting is active.
  final bool enabled;

  /// Whether PII is scrubbed from outgoing events. Keep true in production.
  final bool scrubPII;

  /// Fraction of transactions sampled for tracing, in `[0.0, 1.0]`.
  final double tracesSampleRate;

  /// Optional environment tag. Null lets the native SDK infer it from `requestId`.
  final String? environment;

  /// Serializes to a primitives-only map, omitting null fields.
  Map<String, Object?> toMap() => <String, Object?>{
    if (dsn != null) 'dsn': dsn,
    'enabled': enabled,
    'scrubPII': scrubPII,
    'tracesSampleRate': tracesSampleRate,
    if (environment != null) 'environment': environment,
  };
}

/// Top-level SDK configuration supplied once via `Voqal.setup`.
///
/// Tokens are intentionally NOT part of this object — they rotate frequently and
/// are pushed separately via `Voqal.setCredentials`.
class VoqalConfig {
  /// Creates an immutable configuration.
  ///
  /// [requestId] defaults to `prod-flutter`; a missing value must never silently
  /// route to staging, so the default carries the `prod-` prefix the engine uses
  /// for production MCP routing.
  const VoqalConfig({
    required this.apiKey,
    this.requestId = defaultRequestId,
    this.agentUrl,
    this.theme = const VoqalTheme(),
    this.home = const VoqalHome(),
    this.conversationTimeoutSeconds,
    this.hapticsEnabled,
    this.observability,
    this.presentationStyle = VoqalPresentationStyle.sheet,
    this.headerTitle,
    this.headerIcon,
    this.actionButtonEnabled = false,
    this.actionButtonIcon,
    this.actionButtonDismissOnTap = true,
    this.forwardedHeaders,
    this.bookingMode = VoqalBookingMode.server,
    this.addFundsButtonTitle = defaultAddFundsButtonTitle,
    this.dismissOnAddFunds = true,
    this.hostActionTimeoutSeconds = defaultHostActionTimeoutSeconds,
    this.userLocation,
    this.allowedLinkSchemes = const <String>{},
    this.dismissOnOpenInApp = true,
  }) : assert(
         hostActionTimeoutSeconds > 0,
         'VoqalConfig.hostActionTimeoutSeconds must be positive',
       );

  /// Default environment-routing request id (production MCP).
  static const String defaultRequestId = 'prod-flutter';

  /// Default Add-funds button title.
  static const VoqalLocalizedText defaultAddFundsButtonTitle =
      VoqalLocalizedText(en: 'Add funds', ar: 'إضافة رصيد');

  /// Default wait for `Voqal.onBookingConfirmed` before the booking's outcome
  /// is reported as unknown. Generous because the user may top up their wallet meanwhile.
  static const int defaultHostActionTimeoutSeconds = 300;

  /// Publishable tenant key (`pk_live_...`), sent as `X-Voqal-Key`.
  final String apiKey;

  /// Environment-routing request id. Engine routes by prefix (`prod-` / `stg-`).
  final String requestId;

  /// Optional HTTPS engine base URL override. Null uses the SDK's baked endpoint.
  final String? agentUrl;

  /// Visual theme tokens.
  final VoqalTheme theme;

  /// Opening-glance configuration.
  final VoqalHome home;

  /// Idle window after which the conversation resets. Null uses the native default.
  final int? conversationTimeoutSeconds;

  /// Whether haptic feedback is enabled. Null uses the native default.
  final bool? hapticsEnabled;

  /// Optional off-device diagnostics options (iOS only in v1).
  final VoqalObservability? observability;

  /// How the assistant is presented. Defaults to a dismissible slide-up sheet;
  /// set to [VoqalPresentationStyle.fullScreen] for a full, edge-to-edge app screen.
  final VoqalPresentationStyle presentationStyle;

  /// Brand title shown in the sheet header (e.g. `'Rabbit'`). Null shows `'Voqal'`.
  final String? headerTitle;

  /// Brand logo shown in the sheet header. Null shows the default Voqal mark.
  /// Resolved to bytes at [Voqal.setup] time, so it is not part of [toMap].
  final VoqalImage? headerIcon;

  /// When true, renders an optional accent-colored action button to the right of
  /// the voice wave. Tapping it invokes [Voqal.onActionButtonTapped] so the host
  /// can navigate (e.g. `Navigator.push` to a checkout page). Default false (opt-in).
  final bool actionButtonEnabled;

  /// Optional glyph for the action button. Null shows a default shopping-bag icon.
  /// Resolved to bytes at [Voqal.setup] time, so it is not part of [toMap].
  final VoqalImage? actionButtonIcon;

  /// Whether tapping the action button dismisses the assistant before firing the
  /// callback (default true), so the host is back on its own screen to navigate.
  final bool actionButtonDismissOnTap;

  /// Optional provider of developer headers to forward to your own backend on
  /// every turn-serving request. Return a **fresh** map each call — it is read
  /// live, so a rotating value (e.g. a short-lived `Authorization`) always sends
  /// its current value. Each entry reaches the engine namespaced as
  /// `X-Voqal-Forward-<name>: <value>`; the engine strips the prefix and forwards
  /// it to your tenant's backend(s).
  ///
  /// Null (the default) forwards nothing, so existing integrations are unaffected.
  /// Reserved Voqal control headers (`X-Token`, `X-Voqal-Key`, `X-Request-Id`,
  /// `X-Client-Metadata`, `Content-Type`, `Accept`) are dropped if supplied — they
  /// can never override the SDK's own headers — while `Authorization` **is**
  /// forwarded. At most 32 headers are sent.
  ///
  /// This provider is a function, so it is not part of [toMap]; the SDK reads it,
  /// namespaces its output, and pushes the result to the native layer separately.
  final Map<String, String> Function()? forwardedHeaders;

  /// Who completes a confirmed booking. [VoqalBookingMode.server] (the default)
  /// lets Voqal book it, showing an Add-funds card when the wallet is short.
  /// [VoqalBookingMode.host] hands it to `Voqal.onBookingConfirmed`, which you
  /// must then set: in host mode Voqal never books it, so a missing handler is
  /// reported as a failed booking.
  final VoqalBookingMode bookingMode;

  /// Title of the Add-funds card's button, in English and Arabic.
  final VoqalLocalizedText addFundsButtonTitle;

  /// Whether the assistant closes before `Voqal.onAddFundsTapped` fires (default
  /// true), so a wallet screen you open there stays in front.
  final bool dismissOnAddFunds;

  /// How long the SDK waits for `Voqal.onBookingConfirmed` before reporting the
  /// booking's outcome as unknown (`host_timeout`). Must be positive. Default 300.
  final int hostActionTimeoutSeconds;

  /// The user's location as captured by your app, sent with every turn so the
  /// assistant can answer "near me" without asking for an area. Voqal never asks
  /// for location permission: your app does. A later `Voqal.setUserLocation` or
  /// `Voqal.clearUserLocation` wins. Null (the default) leaves a location set
  /// at runtime untouched; `Voqal.clearUserLocation` is the explicit clear.
  final VoqalLocation? userLocation;

  /// Link schemes a marketplace card may open besides `https`, such as your
  /// app's own deep-link scheme (`{'padelfinder'}`). Case does not matter.
  /// Empty (the default) opens only https links; a card link with any other
  /// scheme is ignored and logged. `javascript`, `data`, `file`, `vbscript`,
  /// `content`, `intent` and `sms` are never opened, even if listed. Works the
  /// same on iOS and Android.
  final Set<String> allowedLinkSchemes;

  /// Whether the assistant closes before an open-in-app tap reaches your app
  /// (default true): `Voqal.onListingTapped` or `Voqal.onOpenMatchTapped`. The
  /// same as [dismissOnAddFunds], so the screen you open there stays in front.
  final bool dismissOnOpenInApp;

  /// Serializes to a primitives-only map for the method channel.
  ///
  /// Omits null fields so the native bridges fall back to their own defaults.
  Map<String, Object?> toMap() => <String, Object?>{
    'apiKey': apiKey,
    'requestId': requestId,
    if (agentUrl != null) 'agentUrl': agentUrl,
    'theme': theme.toMap(),
    'home': home.toMap(),
    if (conversationTimeoutSeconds != null)
      'conversationTimeoutSeconds': conversationTimeoutSeconds,
    if (hapticsEnabled != null) 'hapticsEnabled': hapticsEnabled,
    if (observability != null) 'observability': observability!.toMap(),
    'presentationStyle': presentationStyle.wireValue,
    if (headerTitle != null) 'headerTitle': headerTitle,
    if (actionButtonEnabled) 'actionButtonEnabled': true,
    if (actionButtonEnabled)
      'actionButtonDismissOnTap': actionButtonDismissOnTap,
    'bookingMode': bookingMode.wireValue,
    'addFundsButtonTitle': addFundsButtonTitle.toMap(),
    'dismissOnAddFunds': dismissOnAddFunds,
    'hostActionTimeoutSeconds': hostActionTimeoutSeconds,
    if (userLocation != null) 'userLocation': userLocation!.toMap(),
    if (allowedLinkSchemes.isNotEmpty)
      'allowedLinkSchemes': allowedLinkSchemes.toList()..sort(),
    'dismissOnOpenInApp': dismissOnOpenInApp,
  };
}
