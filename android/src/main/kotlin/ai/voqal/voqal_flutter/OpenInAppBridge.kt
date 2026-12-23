package ai.voqal.voqal_flutter

import ai.voqal.sdk.VoqalDelegate
import ai.voqal.sdk.VoqalListingHandler
import ai.voqal.sdk.VoqalOpenMatchHandler

/**
 * Builds the delegate handed to `VoqalSDK.present`: the plugin's own [base], adopting
 * [VoqalListingHandler] and [VoqalOpenMatchHandler] only when Dart set the matching handler.
 *
 * The SDK decides from the interfaces alone (an adopted listing handler changes what a listing tap
 * does; an adopted match handler shows the "Open in app" button), so a handler Dart never set must
 * not be adopted at all.
 */
internal object OpenInAppBridge {

    /** Whether Dart set each handler, as sent with `present`. */
    data class Handlers(val hasListing: Boolean, val hasOpenMatch: Boolean) {
        companion object {
            /** Reads the `present` arguments; anything missing or malformed means not set. */
            fun from(arguments: Any?): Handlers {
                val map = arguments as? Map<*, *>
                return Handlers(
                    hasListing = map?.get("hasListingHandler") == true,
                    hasOpenMatch = map?.get("hasOpenMatchHandler") == true,
                )
            }
        }
    }

    /**
     * The delegate for [handlers]: [base] itself when none is set, else [base] plus the adopted
     * handlers, which hand the id to [notifyDart] with the Dart method's name.
     */
    fun delegateFor(base: VoqalDelegate, handlers: Handlers, notifyDart: (method: String, id: String) -> Unit): VoqalDelegate =
        when {
            handlers.hasListing && handlers.hasOpenMatch ->
                object : VoqalDelegate by base, VoqalListingHandler, VoqalOpenMatchHandler {
                    override fun onListingTapped(listingId: String) = notifyDart(LISTING_METHOD, listingId)
                    override fun onOpenMatchTapped(matchId: String) = notifyDart(OPEN_MATCH_METHOD, matchId)
                }
            handlers.hasListing ->
                object : VoqalDelegate by base, VoqalListingHandler {
                    override fun onListingTapped(listingId: String) = notifyDart(LISTING_METHOD, listingId)
                }
            handlers.hasOpenMatch ->
                object : VoqalDelegate by base, VoqalOpenMatchHandler {
                    override fun onOpenMatchTapped(matchId: String) = notifyDart(OPEN_MATCH_METHOD, matchId)
                }
            else -> base
        }

    /** The arguments Dart's tap handlers read. */
    fun tapArguments(id: String): Map<String, Any?> = mapOf("id" to id)

    const val LISTING_METHOD = "onListingTapped"
    const val OPEN_MATCH_METHOD = "onOpenMatchTapped"
}
