package ai.voqal.voqal_flutter

import ai.voqal.sdk.VoqalDelegate
import ai.voqal.sdk.VoqalListingHandler
import ai.voqal.sdk.VoqalOpenMatchHandler
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertSame
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

internal class OpenInAppBridgeTest {

    private val base = object : VoqalDelegate {
        override fun getToken() = "token"
        override fun getMetadata(): String? = "{}"
    }
    private val sent = mutableListOf<Pair<String, String>>()
    private fun delegate(listing: Boolean, match: Boolean) =
        OpenInAppBridge.delegateFor(base, OpenInAppBridge.Handlers(listing, match)) { method, id -> sent += method to id }

    @Test
    fun delegateFor_withNoHandlers_isThePluginDelegateItself() {
        assertSame(base, delegate(listing = false, match = false))
    }

    @Test
    fun delegateFor_listingOnly_adoptsOnlyTheListingHandler() {
        val adopted = delegate(listing = true, match = false)

        assertEquals(true to false, (adopted is VoqalListingHandler) to (adopted is VoqalOpenMatchHandler))
    }

    @Test
    fun delegateFor_openMatchOnly_adoptsOnlyTheOpenMatchHandler() {
        val adopted = delegate(listing = false, match = true)

        assertEquals(false to true, (adopted is VoqalListingHandler) to (adopted is VoqalOpenMatchHandler))
    }

    @Test
    fun delegateFor_both_forwardsEachIdToItsDartMethod() {
        val adopted = delegate(listing = true, match = true)

        (adopted as VoqalListingHandler).onListingTapped("mk_1042")
        (adopted as VoqalOpenMatchHandler).onOpenMatchTapped("8812")

        assertEquals(listOf("onListingTapped" to "mk_1042", "onOpenMatchTapped" to "8812"), sent)
    }

    @Test
    fun delegateFor_keepsServingTheBaseCredentials() {
        val adopted = delegate(listing = true, match = true)

        assertEquals("token" to "{}", adopted.getToken() to adopted.getMetadata())
    }

    @Test
    fun handlersFrom_readsThePresentFlags() {
        val handlers = OpenInAppBridge.Handlers.from(mapOf("hasListingHandler" to true, "hasOpenMatchHandler" to false))

        assertEquals(OpenInAppBridge.Handlers(hasListing = true, hasOpenMatch = false), handlers)
    }

    @Test
    fun handlersFrom_missingOrMalformedArguments_meanNoHandlers() {
        val parsed = listOf(null, "x", mapOf("hasListingHandler" to "true")).map(OpenInAppBridge.Handlers::from)

        assertTrue(parsed.all { !it.hasListing && !it.hasOpenMatch })
    }

    @Test
    fun tapArguments_carryTheId() {
        assertEquals(mapOf("id" to "8812"), OpenInAppBridge.tapArguments("8812"))
    }
}
