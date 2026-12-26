package dev.arthiq.arthiq

/**
 * Stable identity of one notification posting: the app, the system key
 * (package, id, tag, user) and the time it was posted. Re-delivery of the
 * same posting, for example after a listener rebind or a retry, has the same
 * identity; a new posting, even with identical text, does not.
 */
object NotificationIdentity {
    fun of(packageName: String, key: String?, postTime: Long): String =
        "n|$packageName|${key ?: ""}|$postTime"
}
