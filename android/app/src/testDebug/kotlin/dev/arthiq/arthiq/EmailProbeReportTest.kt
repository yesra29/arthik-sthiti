package dev.arthiq.arthiq

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class EmailProbeReportTest {
    private val secrets = listOf(
        "secret.person", "hdfcbank", "123456", "OTP", "Rs.2,450", "john", "@", "mailto:", "lunch",
    )

    private fun report(
        fields: List<ProbeField>,
        uris: List<String>,
        pkg: String = "com.google.android.gm",
        allowed: (EmailAddress) -> Boolean = { true },
    ) = EmailProbeReport.build(pkg, fields, uris, allowed)

    @Test
    fun sensitiveContentNeverAppearsInTheReport() {
        val hostile = listOf(
            // An app (or an attacker) controlling field names and class names.
            ProbeField("john.smith@gmail.com", "java.lang.String", null),
            ProbeField("Your OTP is 123456", "java.lang.String", null),
            ProbeField("android.title", "HDFC Bank lunch OTP 123456", null),
            ProbeField("android.text", "java.lang.String", null),
            ProbeField("android.people.list", "java.util.ArrayList", 1),
        )
        val uris = listOf("mailto:secret.person@hdfcbank.net", "content://com.android.contacts/contacts/lookup/john")
        val out = report(fields = hostile, uris = uris)
        for (s in secrets) assertFalse("leaked '$s' in:\n$out", out.contains(s, ignoreCase = true))
        assertTrue(out.contains("singleValidMailtoSender=true")) // only a boolean is reported
    }

    @Test
    fun unknownFieldsAreCountedNotNamed() {
        val out = report(
            listOf(
                ProbeField("android.title", "java.lang.String", null),
                ProbeField("custom.sender.hdfc", "java.lang.String", null),
            ),
            emptyList(),
        )
        assertTrue(out.contains("field android.title type=java.lang.String"))
        assertTrue(out.contains("unknownFields=1"))
        assertFalse(out.contains("custom.sender.hdfc"))
    }

    @Test
    fun badTypeNamesAreReplaced() {
        assertEquals("other", EmailProbeReport.safeType("a b@c.com"))
        assertEquals("java.lang.String", EmailProbeReport.safeType("java.lang.String"))
    }

    @Test
    fun reportsSenderPresenceAsBooleansOnly() {
        val ok = report(emptyList(), listOf("mailto:a@hdfcbank.net"), allowed = { it.domain == "hdfcbank.net" })
        assertTrue(ok.contains("singleValidMailtoSender=true"))
        assertTrue(ok.contains("senderOnAllowlist=true"))
        assertTrue(ok.contains("mailto=1"))
        val none = report(emptyList(), emptyList())
        assertTrue(none.contains("singleValidMailtoSender=false"))
        assertTrue(none.contains("senderOnAllowlist=false"))
        // The probe uses the production validator: ambiguous senders are not "valid".
        val two = report(emptyList(), listOf("mailto:a@hdfcbank.net", "mailto:b@evil.com"))
        assertTrue(two.contains("singleValidMailtoSender=false"))
    }

    @Test
    fun anyEmailClientPackageIsReportedByItsPackageNameOnly() {
        for (p in listOf("com.google.android.gm", "com.samsung.android.email.provider", "org.example.mail", "net.thunderbird.android")) {
            assertTrue(report(emptyList(), emptyList(), p).startsWith("pkg=$p"))
        }
        assertTrue(report(emptyList(), emptyList(), "bad pkg@x.com").startsWith("pkg=other"))
    }

    @Test
    fun probeSourcesNeverReadFieldContents() {
        val forbidden = listOf(
            "EXTRA_TITLE", "EXTRA_TEXT", "EXTRA_BIG_TEXT", "EXTRA_SUB_TEXT", "EXTRA_INFO_TEXT",
            "getCharSequence", "getString(", "getStringArray", "toString(", "\${", ".uri", "Log.d", "Log.v",
            "println", "printStackTrace",
        )
        for (name in listOf("EmailProbeListener.kt", "EmailProbeReport.kt")) {
            val src = File("src/debug/kotlin/dev/arthiq/arthiq/$name").readText()
                .replace(Regex("/\\*.*?\\*/", RegexOption.DOT_MATCHES_ALL), "")
                .lines().filterNot { it.trim().startsWith("//") }.joinToString("\n")
                .replace("sb.toString()", "") // finishing the report builder is the one allowed use
            for (f in forbidden) assertFalse("$name uses $f", src.contains(f))
        }
        // The only logging call is the single Log.i of the finished report.
        val listener = File("src/debug/kotlin/dev/arthiq/arthiq/EmailProbeListener.kt").readText()
        assertEquals(1, Regex("Log\\.").findAll(listener).count())
    }
}
