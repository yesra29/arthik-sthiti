package dev.arthiq.arthiq

/**
 * DEBUG BUILDS ONLY. Builds the diagnostic text for the email probe.
 *
 * The inputs are structure only: field names, field type names, element counts
 * and URI strings that are reduced to counts and booleans. Nothing a user
 * wrote can reach the output: unknown field names are counted, never printed,
 * type names must look like class names, and URIs are never echoed.
 */
class ProbeField(val key: String, val typeName: String, val count: Int?)

object EmailProbeReport {
    /** Field names defined by Android itself; anything else is reported as a count. */
    val KNOWN_KEYS = setOf(
        "android.title", "android.title.big", "android.text", "android.subText", "android.infoText",
        "android.summaryText", "android.bigText", "android.textLines", "android.template",
        "android.people", "android.people.list", "android.messages", "android.messages.historic",
        "android.messagingUser", "android.selfDisplayName", "android.conversationTitle",
        "android.hiddenConversationTitle", "android.isGroupConversation", "android.conversationUnreadMessageCount",
        "android.picture", "android.largeIcon", "android.largeIcon.big", "android.icon", "android.showWhen",
        "android.showChronometer", "android.progress", "android.progressMax", "android.progressIndeterminate",
        "android.appInfo", "android.substName", "android.remoteInputHistory", "android.callPerson",
        "android.backgroundImageUri", "android.compactActions", "android.mediaSession", "android.colorized",
        "android.contains.customView", "android.reduced.images", "android.wearable.EXTENSIONS",
    )

    private val classNamePattern = Regex("^[A-Za-z0-9_.$\\[\\];]{1,80}$")

    fun safeType(name: String): String = if (classNamePattern.matches(name)) name else "other"

    fun build(
        packageName: String,
        fields: List<ProbeField>,
        uris: List<String>,
        senderAllowed: (EmailAddress) -> Boolean,
    ): String {
        // Callers pass only packages the device reports as email clients.
        val sb = StringBuilder("pkg=").append(safeType(packageName))
        val unknown = ArrayList<String>()
        for (f in fields.sortedBy { it.key }) {
            if (f.key in KNOWN_KEYS) {
                sb.append("\n  field ").append(f.key).append(" type=").append(safeType(f.typeName))
                if (f.count != null) sb.append(" count=").append(f.count)
            } else {
                unknown += safeType(f.typeName)
            }
        }
        sb.append("\n  unknownFields=").append(unknown.size)
        if (unknown.isNotEmpty()) sb.append(" types=").append(unknown.sorted().joinToString(","))

        var mailto = 0; var content = 0; var other = 0
        for (u in uris) {
            val t = u.trim().lowercase()
            when {
                t.startsWith("mailto:") -> mailto++
                t.startsWith("content:") -> content++
                else -> other++
            }
        }
        val sender = EmailAddress.singleFromMailtoUris(uris)
        sb.append("\n  personUris=").append(uris.size)
            .append(" mailto=").append(mailto)
            .append(" content=").append(content)
            .append(" other=").append(other)
        sb.append("\n  singleValidMailtoSender=").append(sender != null)
        sb.append("\n  senderOnAllowlist=").append(sender != null && senderAllowed(sender))
        return sb.toString()
    }
}
