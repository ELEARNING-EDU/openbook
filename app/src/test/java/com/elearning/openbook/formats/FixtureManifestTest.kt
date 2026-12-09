package com.elearning.openbook.formats

import org.junit.Assert.*
import org.junit.Test
import java.io.File
import java.security.MessageDigest

class FixtureManifestTest {
    @Test fun requiredFixturesExistAndMatchRecordedBytes() {
        val root = File("src/test/resources/book-formats")
        val manifest = File(root, "manifest.json").readText()
        val entries = Regex("\\{[^}]+}").findAll(manifest).toList()
        assertTrue(entries.size >= 9)
        for (entry in entries) {
            val name = Regex("\"id\"\\s*:\\s*\"([^\"]+)\"").find(entry.value)!!.groupValues[1]
            val hash = Regex("\"sha256\"\\s*:\\s*\"([^\"]+)\"").find(entry.value)!!.groupValues[1]
            val bytes = File(root, name).readBytes()
            val actual = MessageDigest.getInstance("SHA-256").digest(bytes).joinToString("") { "%02x".format(it.toInt() and 255) }
            assertEquals(name, hash, actual)
        }
    }
}
