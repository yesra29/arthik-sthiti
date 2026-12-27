package dev.arthiq.arthiq

import java.io.File
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Different email notification payload shapes (test/fixtures/email_payload_cases.json). The same
 * parsing runs on every manufacturer's Android; these fixtures stand in for the Bundles that
 * Gmail, Samsung Email, Outlook, Yahoo, Proton, K-9/Thunderbird or any other client might post.
 */
class EmailPayloadTest {
    private class Person(override val uri: String?) : UriHolder

    private fun conv(v: Any?): Any? = when (v) {
        JSONObject.NULL -> null
        is JSONObject -> if (v.length() == 1 && v.has("uri")) Person(if (v.isNull("uri")) null else v.getString("uri"))
        else v.keys().asSequence().associateWith { conv(v.get(it)) }
        is JSONArray -> (0 until v.length()).map { conv(v.get(it)) }
        else -> v
    }

    private fun cases(): JSONArray {
        val f = listOf("../../test/fixtures/email_payload_cases.json", "test/fixtures/email_payload_cases.json")
            .map { File(it) }.first { it.exists() }
        return JSONObject(f.readText()).getJSONArray("cases")
    }

    @Suppress("UNCHECKED_CAST")
    private fun extras(c: JSONObject) = conv(c.getJSONObject("extras")) as Map<String, Any?>

    @Test
    fun senderIdentificationAcrossPayloadShapes() {
        val cs = cases()
        assertTrue(cs.length() >= 15)
        val failures = ArrayList<String>()
        for (i in 0 until cs.length()) {
            val c = cs.getJSONObject(i)
            val got = EmailPayload.sender(extras(c))?.value
            val want = if (c.isNull("sender")) null else c.getString("sender")
            if (got != want) failures += "${c.getString("name")}: got $got want $want"
        }
        assertEquals(failures.joinToString("\n"), 0, failures.size)
    }

    @Test
    fun anyEmailClientPassesTheSameGateOnceEnabled() {
        // No client is special: a made-up package behaves exactly like Gmail or Samsung Email.
        val body = "Rs.2,450.00 debited from a/c XX1234 (UPI Ref No 534012345679)"
        for (pkg in listOf("com.google.android.gm", "com.samsung.android.email.provider", "org.example.mail")) {
            val cfg = GateConfig.defaults().copy(
                apps = GateConfig.DEFAULT_APPS + NotificationApp(pkg, AppKind.EMAIL, true),
                emailSenders = setOf("hdfcbank.net"),
            )
            val gates = CaptureGates(cfg)
            val good = mapOf<String, Any?>("android.people.list" to listOf(Person("mailto:alerts@hdfcbank.net")))
            val titleOnly = mapOf<String, Any?>("android.title" to "alerts@hdfcbank.net")
            assertEquals(pkg, GateDecision.ACCEPTED, gates.checkEmailNotification(pkg, EmailPayload.personUris(good), body))
            assertEquals(pkg, GateDecision.REJECTED_SENDER, gates.checkEmailNotification(pkg, EmailPayload.personUris(titleOnly), body))
        }
    }

    @Test
    fun noEmailAppIsHardcoded() {
        assertTrue(GateConfig.DEFAULT_APPS.none { it.kind == AppKind.EMAIL })
        val sources = File("src/main/kotlin/dev/arthiq/arthiq").listFiles()!!.filter { it.extension == "kt" }
        for (f in sources) {
            val text = f.readText()
            for (name in listOf("com.google.android.gm", "com.samsung.android.email", "com.microsoft.office.outlook")) {
                assertFalse("${f.name} hardcodes $name", text.contains(name))
            }
        }
    }
}
