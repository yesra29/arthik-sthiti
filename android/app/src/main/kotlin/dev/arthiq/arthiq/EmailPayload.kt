package dev.arthiq.arthiq

/**
 * Pure, manufacturer-independent reading of a notification's `extras` for email sender identity.
 * Works on a plain [Map] view of the Bundle (built by [ExtrasView] on Android, by test fixtures
 * on the JVM), so every payload shape can be tested without a device.
 *
 * Only structured person URIs are read. Titles, subjects, text and display names never are.
 * Nothing here logs or retains values.
 */
interface UriHolder { val uri: String? }

object EmailPayload {
    // Documented Notification extras keys (androidx/AOSP constants), not app-specific ones.
    const val PEOPLE_LIST = "android.people.list" // Notification.EXTRA_PEOPLE_LIST (API 28)
    const val PEOPLE = "android.people" // Notification.EXTRA_PEOPLE (deprecated, still used)
    const val MESSAGES = "android.messages" // Notification.EXTRA_MESSAGES
    const val HISTORIC_MESSAGES = "android.messages.historic"
    // android.messagingUser (EXTRA_MESSAGING_PERSON) is the device owner, i.e. the recipient. It is
    // deliberately NOT read: it can never identify who sent a message.
    const val SENDER_PERSON = "sender_person" // MessagingStyle.Message bundle key

    /** Every URI-like string the structured person fields declare; [EmailAddress] decides validity. */
    fun personUris(extras: Map<String, Any?>): List<String> {
        val out = ArrayList<String>()
        fun add(v: Any?) {
            when (v) {
                null -> {}
                is String -> out.add(v)
                is UriHolder -> v.uri?.let(out::add)
                is Iterable<*> -> v.forEach { add(it) }
                is Array<*> -> v.forEach { add(it) }
                else -> {} // anything unexpected contributes nothing
            }
        }
        add(extras[PEOPLE_LIST])
        add(extras[PEOPLE])
        for (key in listOf(MESSAGES, HISTORIC_MESSAGES)) {
            val msgs = extras[key]
            val items: List<Any?> = when (msgs) {
                is Iterable<*> -> msgs.toList()
                is Array<*> -> msgs.toList()
                else -> emptyList()
            }
            for (m in items) if (m is Map<*, *>) add(m[SENDER_PERSON])
        }
        return out
    }

    /** The one verified-shape sender address, or null (none, ambiguous, malformed). */
    fun sender(extras: Map<String, Any?>): EmailAddress? =
        EmailAddress.singleFromMailtoUris(personUris(extras))
}
