package dev.arthiq.arthiq

/*
 * Capture gates (sender / package and transaction content). This is a port of
 * lib/domain/gates.dart and must stay in step with it: both are checked against
 * the shared corpus test/fixtures/gate_parity.json. Pure Kotlin on purpose (no
 * Android imports) so it is unit-testable on the JVM.
 *
 * Nothing here logs, prints or retains message text.
 */

enum class GateDecision { ACCEPTED, REJECTED_SENDER, REJECTED_PACKAGE, REJECTED_CONTENT }

enum class AppKind { PAYMENT, BANK, EMAIL }

data class NotificationApp(val packageName: String, val kind: AppKind, val enabled: Boolean = true)

/**
 * Personal messaging apps are NEVER a notification source. Bank SMS comes only
 * from the native SMS receiver. Mirrors MessagingApps in allowlists.dart.
 */
object MessagingApps {
    val blocked: Set<String> = setOf(
        "com.google.android.apps.messaging", "com.samsung.android.messaging", "com.android.mms",
        "com.android.messaging", "com.oneplus.mms", "com.miui.mms", "com.coloros.mms", "com.truecaller",
        "com.whatsapp", "com.whatsapp.w4b", "org.telegram.messenger", "org.telegram.messenger.web",
        "org.thunderdog.challegram", "org.thoughtcrime.securesms", "com.facebook.orca",
        "com.instagram.android", "com.snapchat.android", "com.discord", "jp.naver.line.android",
        "com.viber.voip", "com.skype.raider", "com.microsoft.teams", "com.slack", "im.vector.app",
        "com.imo.android.imoim",
    )

    fun isBlocked(packageName: String): Boolean =
        blocked.contains(packageName.trim()) || blocked.contains(packageName.trim().lowercase())
}

/** A strict, lower-cased, ASCII-only email address. Mirrors EmailAddress in allowlists.dart. */
class EmailAddress private constructor(val value: String) {
    val domain: String get() = value.substring(value.indexOf('@') + 1)

    companion object {
        private val addr = Regex(
            "^[a-z0-9][a-z0-9._%+\\-]{0,63}@[a-z0-9](?:[a-z0-9\\-]{0,61}[a-z0-9])?(?:\\.[a-z0-9](?:[a-z0-9\\-]{0,61}[a-z0-9])?)+$",
        )
        private val domainRe = Regex(
            "^[a-z0-9](?:[a-z0-9\\-]{0,61}[a-z0-9])?(?:\\.[a-z0-9](?:[a-z0-9\\-]{0,61}[a-z0-9])?)+$",
        )

        fun tryParse(raw: String): EmailAddress? {
            val v = raw.trim().lowercase()
            return if (addr.matches(v)) EmailAddress(v) else null
        }

        fun isValidDomain(raw: String): Boolean = domainRe.matches(raw.trim().lowercase())

        /**
         * The single sender address from `mailto:` person URIs, or null when there is none,
         * more than one distinct one, or any malformed one. Display names are never used.
         */
        fun singleFromMailtoUris(uris: Iterable<String>): EmailAddress? {
            var found: EmailAddress? = null
            for (raw in uris) {
                val u = raw.trim()
                if (u.length < 8 || !u.substring(0, 7).equals("mailto:", ignoreCase = true)) continue
                var rest = u.substring(7)
                val q = rest.indexOf('?')
                if (q >= 0) rest = rest.substring(0, q)
                val a = tryParse(rest) ?: return null
                if (found != null && found.value != a.value) return null
                found = a
            }
            return found
        }
    }
}

/** A DLT SMS header such as `AX-HDFCBK-S`. */
class SenderHeader private constructor(val region: String, val header: String, val suffix: String) {
    /** Only service (S) and transactional (T) headers are acceptable. */
    val isTransactional: Boolean get() = suffix == "S" || suffix == "T"

    companion object {
        private val pattern = Regex("^([A-Z0-9]{2})-([A-Z0-9]{3,9})-([A-Z])$")

        fun tryParse(raw: String): SenderHeader? {
            val m = pattern.find(raw.trim().uppercase()) ?: return null
            return SenderHeader(m.groupValues[1], m.groupValues[2], m.groupValues[3])
        }
    }
}

/** User-editable gate configuration; Dart pushes it over Pigeon, these are the defaults. */
data class GateConfig(
    val senders: Set<String>,
    val apps: List<NotificationApp>,
    /** Verified bank sender addresses (contain `@`) and exact domains for email notifications. */
    val emailSenders: Set<String> = DEFAULT_EMAIL_SENDERS,
    /**
     * When false (the product default) payment-app and bank-app notifications
     * need only amount + verb, because "Paid ₹250 to X" carries no account or
     * UPI ref. Raw SMS is never relaxed.
     */
    val requireAccountOrRefForPaymentApps: Boolean = false,
) {
    /** Never returns a messaging app, whatever the stored list says. */
    fun findApp(packageName: String): NotificationApp? {
        if (MessagingApps.isBlocked(packageName)) return null
        return apps.firstOrNull { it.packageName == packageName }
    }

    fun emailSenderAllowed(a: EmailAddress): Boolean {
        val set = emailSenders.map { it.trim().lowercase() }
        return set.contains(a.value) || set.contains(a.domain)
    }

    companion object {
        val DEFAULT_SENDERS = setOf(
            "HDFCBK", "HDFCBN", "SBIINB", "SBIUPI", "SBICRD", "SBIPSG", "ICICIB", "ICICIT",
            "AXISBK", "KOTAKB", "PNBSMS", "BOIIND", "CANBNK", "UNIONB", "IDFCFB", "INDBNK",
            "YESBNK", "PAYTMB",
        )
        val DEFAULT_EMAIL_SENDERS = setOf(
            "hdfcbank.net", "icicibank.com", "axisbank.com", "alerts.sbi.co.in", "kotak.com",
        )
        val DEFAULT_APPS = listOf(
            NotificationApp("com.google.android.apps.nbu.paisa.user", AppKind.PAYMENT),
            NotificationApp("com.phonepe.app", AppKind.PAYMENT),
            NotificationApp("net.one97.paytm", AppKind.PAYMENT),
            NotificationApp("in.org.npci.upiapp", AppKind.PAYMENT),
            NotificationApp("com.dreamplug.androidapp", AppKind.PAYMENT),
            // UNVERIFIED bank-app package names: confirm on a device.
            NotificationApp("com.snapwork.hdfc", AppKind.BANK),
            NotificationApp("com.sbi.lotusintouch", AppKind.BANK),
            NotificationApp("com.csam.icici.bank.imobile", AppKind.BANK),
            NotificationApp("com.axis.mobile", AppKind.BANK),
            NotificationApp("com.msf.kbank.mobile", AppKind.BANK),
            // Email containers: OFF until the user enables one.
            NotificationApp("com.google.android.gm", AppKind.EMAIL, false),
            NotificationApp("com.samsung.android.email.provider", AppKind.EMAIL, false),
            NotificationApp("com.microsoft.office.outlook", AppKind.EMAIL, false),
            NotificationApp("com.yahoo.mobile.client.android.mail", AppKind.EMAIL, false),
            NotificationApp("ch.protonmail.android", AppKind.EMAIL, false),
        )

        fun defaults() = GateConfig(DEFAULT_SENDERS, DEFAULT_APPS)
    }
}

class CaptureGates(private val config: GateConfig) {

    /** Raw SMS and READ_SMS backfill. */
    fun checkSms(sender: String, body: String): GateDecision {
        if (!senderOk(sender)) return GateDecision.REJECTED_SENDER
        return if (passesContent(body, requireAccountOrRef = true)) GateDecision.ACCEPTED
        else GateDecision.REJECTED_CONTENT
    }

    /**
     * Notifications from approved payment and bank apps, by package name and
     * content. Messaging apps are not a source.
     */
    fun checkNotification(packageName: String, body: String): GateDecision {
        val app = config.findApp(packageName)
        if (app == null || !app.enabled) return GateDecision.REJECTED_PACKAGE
        // Email apps have their own, stricter gate and can never pass this one.
        if (app.kind == AppKind.EMAIL) return GateDecision.REJECTED_PACKAGE
        return if (passesContent(body, requireAccountOrRef = config.requireAccountOrRefForPaymentApps))
            GateDecision.ACCEPTED else GateDecision.REJECTED_CONTENT
    }

    /**
     * A notification from an email app. [mailtoUris] are the structured person URIs it carries
     * (never the title or text). Needs: an enabled email app (not a messaging app); exactly one
     * valid sender address from the structured data that, or whose exact domain, is allowlisted;
     * and the content gate WITH an account or reference (never relaxed). An unidentifiable
     * sender is rejected, not guessed.
     */
    fun checkEmailNotification(packageName: String, mailtoUris: Iterable<String>, body: String): GateDecision {
        val app = config.findApp(packageName)
        if (app == null || !app.enabled || app.kind != AppKind.EMAIL) return GateDecision.REJECTED_PACKAGE
        val sender = EmailAddress.singleFromMailtoUris(mailtoUris)
        if (sender == null || !config.emailSenderAllowed(sender)) return GateDecision.REJECTED_SENDER
        return if (passesContent(body, requireAccountOrRef = true)) GateDecision.ACCEPTED
        else GateDecision.REJECTED_CONTENT
    }

    private fun senderOk(raw: String): Boolean {
        val h = SenderHeader.tryParse(raw) ?: return false
        if (!h.isTransactional) return false
        return config.senders.contains(h.header)
    }

    companion object {
        private val I = RegexOption.IGNORE_CASE

        private val amount = Regex("""(?:(?<![a-z])(?:rs\.?|inr)|₹)\s*\d""", I)
        private val verb = Regex(
            """\b(?:debited|debit|credited|credit|withdrawn|spent|sent|paid|received|deposited|refunded|purchased?|deducted)\b""", I,
        )
        private val account = Regex(
            """\b(?:a/?c(?:count)?|acct|card)\b\.?\s*(?:no\.?|number|ending(?:\s+with)?)?\s*[:.\-]?\s*(?:[x*]+\s*)?\d{3,4}(?!\d)""", I,
        )
        private val upiRef = Regex("""\b(?:upi|ref(?:erence)?|rrn)\b(?:[^\d\n]|P2[A-Z]){0,15}\d{6,}""", I)

        private val reject = listOf(
            Regex("""\botp\b""", I),
            Regex("""one[\s-]?time\s+(?:password|pin|passcode)""", I),
            Regex("""verification\s+code|security\s+code|\bcvv\b""", I),
            Regex("""\b(?:over)?due\b(?!\s+to\b)""", I),
            Regex("""\breminder\b""", I),
            Regex("""\boffers?\b""", I),
            Regex("""pre[\s-]?approved""", I),
            Regex("""statement\s+(?:is\s+)?ready""", I),
            Regex("""\b(?:will|to)\s+be\s+(?:debited|credited|charged|deducted)\b""", I),
            Regex("""\b(?:collect|payment|money)\s+requests?\b|\brequested\b""", I),
            Regex("""\b(?:failed|declined|unsuccessful)\b|not\s+successful|could\s+not\s+be\s+processed""", I),
        )

        /** The transaction content gate. */
        fun passesContent(body: String, requireAccountOrRef: Boolean): Boolean {
            if (body.isEmpty() || body.length > 2000) return false
            for (p in reject) if (p.containsMatchIn(body)) return false
            if (!amount.containsMatchIn(body)) return false
            if (!verb.containsMatchIn(body)) return false
            if (requireAccountOrRef && !(account.containsMatchIn(body) || upiRef.containsMatchIn(body))) return false
            return true
        }
    }
}
