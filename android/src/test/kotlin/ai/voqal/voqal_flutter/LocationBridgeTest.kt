package ai.voqal.voqal_flutter

import ai.voqal.sdk.VoqalLocation
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Test
import java.time.Instant

internal class LocationBridgeTest {

    @Test
    fun location_fullDartMap_buildsEveryField() {
        val map = mapOf(
            "latitude" to 30.03012,
            "longitude" to 31.47021,
            "accuracyMeters" to 35.0,
            "label" to "New Cairo, Cairo",
            "address" to "90th St",
            "references" to mapOf("what3words" to "///filled.count.soap"),
            "capturedAtMillis" to 1_797_243_725_000L,
        )

        assertEquals(
            VoqalLocation(
                latitude = 30.03012,
                longitude = 31.47021,
                accuracyMeters = 35.0,
                label = "New Cairo, Cairo",
                address = "90th St",
                references = mapOf("what3words" to "///filled.count.soap"),
                capturedAt = Instant.ofEpochMilli(1_797_243_725_000L),
            ),
            LocationBridge.location(map),
        )
    }

    @Test
    fun location_integerCoordinatesFromDart_areWidenedToDouble() {
        assertEquals(VoqalLocation(30.0, 31.0), LocationBridge.location(mapOf("latitude" to 30, "longitude" to 31)))
    }

    @Test
    fun location_null_returnsNullSoTheSdkClears() {
        assertNull(LocationBridge.location(null))
    }

    @Test
    fun location_missingLongitude_returnsNull() {
        assertNull(LocationBridge.location(mapOf("latitude" to 30.0)))
    }

    @Test
    fun location_nonStringReference_isDropped() {
        val map = mapOf("latitude" to 30.0, "longitude" to 31.0, "references" to mapOf("osm_id" to 42, "plus_code" to "X"))

        assertEquals(mapOf("plus_code" to "X"), LocationBridge.location(map)?.references)
    }
}
