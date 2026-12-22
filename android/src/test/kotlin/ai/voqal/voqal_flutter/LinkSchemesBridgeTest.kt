package ai.voqal.voqal_flutter

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test

internal class LinkSchemesBridgeTest {

    @Test
    fun schemes_dartList_becomesASet() {
        assertEquals(setOf("myapp", "padelfinder"), LinkSchemesBridge.schemes(listOf("myapp", "padelfinder")))
    }

    @Test
    fun schemes_absent_isEmpty() {
        assertEquals(emptySet<String>(), LinkSchemesBridge.schemes(null))
    }

    @Test
    fun schemes_nonStringEntries_areDropped() {
        assertEquals(setOf("myapp"), LinkSchemesBridge.schemes(listOf("myapp", 7, null)))
    }

    @Test
    fun schemes_notAList_isEmpty() {
        assertEquals(emptySet<String>(), LinkSchemesBridge.schemes("myapp"))
    }
}
