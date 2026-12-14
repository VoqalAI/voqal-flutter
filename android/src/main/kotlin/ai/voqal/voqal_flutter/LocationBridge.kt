package ai.voqal.voqal_flutter

import ai.voqal.sdk.VoqalLocation
import java.time.Instant

/**
 * Maps the Dart `VoqalLocation.toMap()` channel map to the native [VoqalLocation].
 *
 * Pure and side-effect free so it is unit-testable without a Flutter engine. It only converts
 * types; every rule (bounds, lengths, reference keys) is the native SDK's, applied when the
 * result reaches `VoqalSDK.setUserLocation`.
 */
internal object LocationBridge {

    /**
     * The location in [arguments], or null when there is none or it lacks numeric coordinates.
     * A malformed entry inside an optional field is dropped rather than failing the whole map.
     */
    fun location(arguments: Any?): VoqalLocation? {
        val map = arguments as? Map<*, *> ?: return null
        val latitude = (map["latitude"] as? Number)?.toDouble() ?: return null
        val longitude = (map["longitude"] as? Number)?.toDouble() ?: return null
        return VoqalLocation(
            latitude = latitude,
            longitude = longitude,
            accuracyMeters = (map["accuracyMeters"] as? Number)?.toDouble(),
            label = map["label"] as? String,
            address = map["address"] as? String,
            references = references(map["references"]),
            capturedAt = (map["capturedAtMillis"] as? Number)?.toLong()?.let(Instant::ofEpochMilli),
        )
    }

    private fun references(value: Any?): Map<String, String> {
        val map = value as? Map<*, *> ?: return emptyMap()
        return map.entries
            .mapNotNull { (key, entry) -> if (key is String && entry is String) key to entry else null }
            .toMap()
    }
}
