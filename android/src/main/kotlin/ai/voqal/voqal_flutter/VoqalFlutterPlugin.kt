package ai.voqal.voqal_flutter

import ai.voqal.sdk.VoqalActionButton
import ai.voqal.sdk.VoqalBookingDetails
import ai.voqal.sdk.VoqalBookingResult
import ai.voqal.sdk.VoqalConfiguration
import ai.voqal.sdk.VoqalDelegate
import ai.voqal.sdk.VoqalHome
import ai.voqal.sdk.VoqalSDK
import ai.voqal.sdk.VoqalTheme
import ai.voqal.sdk.VoqalWrapper
import android.app.Activity
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Handler
import android.os.Looper
import android.util.Base64
import android.util.Log
import androidx.activity.ComponentActivity
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import kotlinx.coroutines.suspendCancellableCoroutine

/**
 * Thin Flutter bridge over the native Voqal Android SDK.
 *
 * The SDK launches its own full-screen experience, so the bridge only forwards
 * configuration, pushed credentials, and the prewarm/present calls. The
 * MethodChannel is async but [VoqalDelegate] reads the token synchronously, so
 * Dart pushes credentials down (refreshing them on rotation) and the delegate
 * serves an in-memory cache. The token is never logged, persisted, or returned
 * across the channel.
 */
class VoqalFlutterPlugin : FlutterPlugin, MethodCallHandler, ActivityAware {

    private lateinit var channel: MethodChannel
    private var activity: Activity? = null
    // Lazy so the plugin can be constructed in JVM unit tests (no main Looper there).
    private val mainHandler by lazy { Handler(Looper.getMainLooper()) }

    // Application context, cached for Sentry init (which outlives any Activity).
    private var appContext: Context? = null

    // Latest credentials pushed from Dart. In-memory only — never persisted.
    @Volatile private var cachedToken: String = ""
    @Volatile private var cachedMetadata: String? = null

    // Latest forwarded headers pushed from Dart, under the developer's own names; the
    // native SDK adds "X-Voqal-Forward-" once on the wire. In-memory only. The delegate's getForwardedHeaders()
    // (voqal-sdk 2.0.0) serves these to the native SDK per request (see the
    // cross-platform PROTOCOL.md).
    @Volatile private var cachedForwardedHeaders: Map<String, String> = emptyMap()

    // Booking calls waiting for Dart; failed on engine detach. Touched on the main thread only.
    private val pendingBookingReplies = PendingBookingReplies()

    private val delegate = object : VoqalDelegate {
        override fun getToken(): String = cachedToken
        override fun getMetadata(): String? = cachedMetadata
        override fun getForwardedHeaders(): Map<String, String> = cachedForwardedHeaders
        override fun onUploadResult(result: String) {
            // No-op for v1 (matches iOS). Wire a Dart listener before forwarding.
        }

        override fun onError(error: Throwable) {
            // Log the Throwable only — never the token or metadata.
            Log.e("VoqalFlutter", "Voqal error", error)
            val arguments = ErrorReport.arguments(error) ?: return
            mainHandler.post { channel.invokeMethod("onError", arguments) }
        }

        override fun onActionButtonTapped() {
            // Forward to Dart on the main thread so the Flutter app can navigate. A tap can
            // only follow present()/prewarm(), which follow onAttachedToEngine, so `channel`
            // is initialized; a tap arriving after detach is a harmless dropped no-op.
            mainHandler.post { channel.invokeMethod("onActionButtonTapped", null) }
        }

        // Hands the booking to Dart's Voqal.onBookingConfirmed and suspends until it replies.
        // Cancellable, so the SDK's hostActionTimeoutSeconds (withTimeout) can end the wait.
        override suspend fun onBookingConfirmed(details: VoqalBookingDetails): VoqalBookingResult? =
            suspendCancellableCoroutine { continuation ->
                mainHandler.post {
                    // The SDK may have stopped waiting (timeout, barge-in) before this ran.
                    if (!continuation.isActive) return@post
                    channel.invokeMethod(
                        "onBookingConfirmed",
                        details.fields,
                        pendingBookingReplies.track(continuation),
                    )
                }
            }

        override fun onAddFundsTapped(amount: Double?, currency: String?) {
            val arguments = BookingBridge.addFundsArguments(amount, currency)
            mainHandler.post { channel.invokeMethod("onAddFundsTapped", arguments) }
        }
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "voqal_flutter")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        pendingBookingReplies.failAll()
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "setup" -> {
                val config = call.arguments as? Map<*, *>
                    ?: return result.error("bad_args", "setup expects a configuration map", null)
                VoqalSDK.setup(configuration(config))
                enableObservability(config["observability"] as? Map<*, *>)
                result.success(null)
            }

            "setCredentials" -> {
                val token = call.argument<String>("token")
                    ?: return result.error("bad_args", "setCredentials expects a token", null)
                cachedToken = token
                cachedMetadata = call.argument<String>("metadata")
                result.success(null)
            }

            "setForwardedHeaders" -> {
                @Suppress("UNCHECKED_CAST")
                cachedForwardedHeaders =
                    (call.argument<Map<String, String>>("headers")) ?: emptyMap()
                result.success(null)
            }

            "setUserLocation" -> {
                // Null clears; the native SDK validates and clears on invalid input too.
                VoqalSDK.setUserLocation(LocationBridge.location(call.arguments))
                result.success(null)
            }

            "prewarm" -> {
                VoqalSDK.prewarm(delegate)
                result.success(null)
            }

            "present" -> {
                val host = activity as? ComponentActivity
                    ?: return result.error(
                        "no_activity",
                        "present requires a foreground ComponentActivity (FlutterActivity)",
                        null,
                    )
                val handlers = OpenInAppBridge.Handlers.from(call.arguments)
                VoqalSDK.present(host, OpenInAppBridge.delegateFor(delegate, handlers, ::notifyOpenInApp))
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    /** Forwards an open-in-app tap to Dart on the main thread, like the Add-funds tap. */
    private fun notifyOpenInApp(method: String, id: String) {
        val arguments = OpenInAppBridge.tapArguments(id)
        mainHandler.post { channel.invokeMethod(method, arguments) }
    }

    /**
     * Enables off-device diagnostics (Sentry) unless explicitly disabled.
     *
     * Default-on with the baked Voqal DSN: a missing `observability` map still
     * starts Sentry with safe defaults (PII scrubbed). Init is wrapped so a
     * Sentry failure can never break `setup`.
     */
    private fun enableObservability(observability: Map<*, *>?) {
        if (observability?.get("enabled") as? Boolean == false) return
        val context = appContext ?: return
        val options = VoqalSentryBridge.Options(
            dsn = observability?.get("dsn") as? String,
            environment = observability?.get("environment") as? String,
            scrubPii = observability?.get("scrubPII") as? Boolean ?: true,
            tracesSampleRate = (observability?.get("tracesSampleRate") as? Number)?.toDouble() ?: 1.0,
        )
        // Broad catch is deliberate: third-party init must never fail setup.
        try {
            VoqalSentryBridge.enable(context, options)
        } catch (error: Throwable) {
            Log.w("VoqalFlutter", "Sentry init skipped: ${error.javaClass.simpleName}")
        }
    }

    private fun configuration(config: Map<*, *>): VoqalConfiguration {
        val defaults = VoqalConfiguration(requestId = DEFAULT_REQUEST_ID)
        return VoqalConfiguration(
            requestId = config["requestId"] as? String ?: DEFAULT_REQUEST_ID,
            apiKey = config["apiKey"] as? String,
            agentUrl = config["agentUrl"] as? String,
            theme = theme(config["theme"] as? Map<*, *>),
            home = home(config["home"] as? Map<*, *>),
            hapticsEnabled = config["hapticsEnabled"] as? Boolean ?: true,
            conversationTimeoutSeconds = (config["conversationTimeoutSeconds"] as? Number)?.toLong() ?: 7200L,
            presentationStyle = when (config["presentationStyle"] as? String) {
                "fullScreen" -> VoqalConfiguration.PresentationStyle.FULL_SCREEN
                else -> VoqalConfiguration.PresentationStyle.SHEET
            },
            headerTitle = config["headerTitle"] as? String,
            headerIcon = decodeIcon(config["headerIconPngBase64"] as? String),
            actionButton = actionButton(config),
            bookingMode = BookingBridge.bookingMode(config["bookingMode"]),
            addFundsButtonTitle = BookingBridge.localizedText(config["addFundsButtonTitle"])
                ?: defaults.addFundsButtonTitle,
            dismissOnAddFunds = config["dismissOnAddFunds"] as? Boolean ?: defaults.dismissOnAddFunds,
            dismissOnOpenInApp = config["dismissOnOpenInApp"] as? Boolean ?: defaults.dismissOnOpenInApp,
            hostActionTimeoutSeconds = BookingBridge.timeoutSeconds(config["hostActionTimeoutSeconds"])
                ?: defaults.hostActionTimeoutSeconds,
            wrapper = (config["wrapperVersion"] as? String)?.let { VoqalWrapper(VoqalWrapper.FLUTTER, it) },
            userLocation = LocationBridge.location(config["userLocation"]),
            allowedLinkSchemes = LinkSchemesBridge.schemes(config["allowedLinkSchemes"]),
        )
    }

    /** Builds the optional action button from the config map, or null when disabled. */
    private fun actionButton(config: Map<*, *>): VoqalActionButton? {
        if (config["actionButtonEnabled"] as? Boolean != true) return null
        return VoqalActionButton(
            icon = decodeIcon(config["actionButtonIconPngBase64"] as? String),
            dismissOnTap = config["actionButtonDismissOnTap"] as? Boolean ?: true,
        )
    }

    /** Decodes a base64 PNG (the header logo, sent from Dart) to a Bitmap. */
    private fun decodeIcon(base64: String?): Bitmap? {
        if (base64.isNullOrEmpty()) return null
        return try {
            val bytes = Base64.decode(base64, Base64.DEFAULT)
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
        } catch (e: IllegalArgumentException) {
            Log.w("VoqalFlutter", "Ignoring malformed header icon", e)
            null
        }
    }

    private fun theme(map: Map<*, *>?): VoqalTheme {
        if (map == null) return VoqalTheme()
        return VoqalTheme(
            accent = map["accent"] as? String ?: "#2d5bff",
            accent2 = map["accent2"] as? String,
            appearance = appearance(map["appearance"] as? String),
            radius = (map["radius"] as? Number)?.toFloat() ?: 20f,
        )
    }

    private fun home(map: Map<*, *>?): VoqalHome {
        if (map == null) return VoqalHome()
        @Suppress("UNCHECKED_CAST")
        val ctas = (map["pinnedCTAs"] as? List<String>) ?: emptyList()
        return VoqalHome(
            userName = map["userName"] as? String,
            pinnedCTAs = ctas,
            showAgentGlance = map["showAgentGlance"] as? Boolean ?: true,
        )
    }

    private fun appearance(value: String?): VoqalTheme.Appearance = when (value) {
        "light" -> VoqalTheme.Appearance.LIGHT
        "dark" -> VoqalTheme.Appearance.DARK
        else -> VoqalTheme.Appearance.AUTO
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    private companion object {
        const val DEFAULT_REQUEST_ID = "prod-flutter"
    }
}
