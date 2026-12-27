package dev.arthiq.arthiq

import java.io.File
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Runs the email gates over test/fixtures/email_gate_cases.json, the table the Dart gates also pass. */
class EmailGatesTest {
    private fun name(d: GateDecision) = when (d) {
        GateDecision.ACCEPTED -> "accepted"
        GateDecision.REJECTED_SENDER -> "rejectedSender"
        GateDecision.REJECTED_PACKAGE -> "rejectedPackage"
        GateDecision.REJECTED_CONTENT -> "rejectedContent"
    }

    private fun fixture(): JSONObject {
        val file = listOf("../../test/fixtures/email_gate_cases.json", "test/fixtures/email_gate_cases.json")
            .map { File(it) }.first { it.exists() }
        return JSONObject(file.readText())
    }

    private fun list(a: org.json.JSONArray) = (0 until a.length()).map { a.getString(it) }

    @Test
    fun matchesSharedCases() {
        val f = fixture()
        val enabled = list(f.getJSONArray("enabledPackages")).toSet()
        val cfg = GateConfig.defaults().copy(
            // Email apps are chosen by the user from what the device detects; Gmail and Samsung
            // Email are just examples, plus one made-up client and one that is left off.
            apps = GateConfig.DEFAULT_APPS + enabled.map { NotificationApp(it, AppKind.EMAIL, true) } +
                NotificationApp("com.samsung.android.email.provider", AppKind.EMAIL, false),
            emailSenders = list(f.getJSONArray("emailSenders")).toSet(),
        )
        val gates = CaptureGates(cfg)
        val cases = f.getJSONArray("cases")
        assertTrue(cases.length() > 30)
        val failures = ArrayList<String>()
        for (i in 0 until cases.length()) {
            val c = cases.getJSONObject(i)
            val got = gates.checkEmailNotification(c.getString("package"), list(c.getJSONArray("uris")), c.getString("body"))
            if (name(got) != c.getString("expected")) failures += "${c.getString("name")}: got ${name(got)}"
        }
        assertEquals(failures.joinToString("\n"), 0, failures.size)
    }

    @Test
    fun emailAppsCannotUsePlainNotificationGate() {
        val cfg = GateConfig.defaults().copy(
            apps = GateConfig.DEFAULT_APPS + NotificationApp("com.google.android.gm", AppKind.EMAIL, true),
        )
        val body = "Rs.250.00 debited from a/c XX1234 (UPI Ref No 534012345679)"
        assertEquals(GateDecision.REJECTED_PACKAGE, CaptureGates(cfg).checkNotification("com.google.android.gm", body))
    }

    @Test
    fun messagingAppsAreNeverASourceEvenIfConfiguredAndEnabled() {
        val body = "Rs.250.00 debited from a/c XX1234 (UPI Ref No 534012345679)"
        for (pkg in MessagingApps.blocked) {
            val cfg = GateConfig.defaults().copy(apps = listOf(NotificationApp(pkg, AppKind.PAYMENT, true)))
            val g = CaptureGates(cfg)
            assertNull(pkg, cfg.findApp(pkg))
            assertEquals(pkg, GateDecision.REJECTED_PACKAGE, g.checkNotification(pkg, body))
            assertEquals(pkg, GateDecision.REJECTED_PACKAGE, g.checkEmailNotification(pkg, listOf("mailto:a@hdfcbank.net"), body))
        }
        for (p in listOf("com.google.android.apps.messaging", "com.samsung.android.messaging", "com.whatsapp", "org.telegram.messenger")) {
            assertTrue(p, MessagingApps.isBlocked(p))
        }
        assertTrue(GateConfig.DEFAULT_APPS.none { MessagingApps.isBlocked(it.packageName) })
    }

    @Test
    fun senderComesOnlyFromMailtoUris() {
        assertNull(EmailAddress.singleFromMailtoUris(listOf("HDFC Bank <a@hdfcbank.net>")))
        assertNull(EmailAddress.singleFromMailtoUris(listOf("a@hdfcbank.net")))
        assertNull(EmailAddress.singleFromMailtoUris(listOf("mailto:a@hdfcbank.net", "mailto:b@evil.com")))
        assertEquals("a@hdfcbank.net", EmailAddress.singleFromMailtoUris(listOf("MAILTO:A@HDFCBank.net?x=1"))?.value)
        assertFalse(EmailAddress.isValidDomain("*.bank.com"))
    }
}
