package ai.voqal.voqal_flutter

/**
 * Maps Dart's `allowedLinkSchemes` (sent as a sorted list, only when not empty) to the native
 * `VoqalConfiguration.allowedLinkSchemes`.
 *
 * It only converts types: case-insensitive matching and the always-refused schemes are the native
 * SDK's rules, the same on Android and iOS.
 */
internal object LinkSchemesBridge {

    /** The schemes in [value], or none when it is absent or not a list; non-strings are dropped. */
    fun schemes(value: Any?): Set<String> =
        (value as? List<*>)?.filterIsInstance<String>()?.toSet() ?: emptySet()
}
