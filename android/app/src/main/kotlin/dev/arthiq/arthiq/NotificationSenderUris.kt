package dev.arthiq.arthiq

import android.os.Bundle

/**
 * Person URIs a notification declares (people list, messaging-style senders, legacy people
 * extra), read from standard Notification extras only. Only URI strings are returned;
 * [EmailAddress.singleFromMailtoUris] decides which, if any, identifies a sender. Used by the
 * email gate and the debug-only probe so both see exactly the same thing. The parsing itself
 * is [EmailPayload], which is tested against payload fixtures without a device.
 */
object NotificationSenderUris {
    fun collect(extras: Bundle): List<String> = EmailPayload.personUris(ExtrasView.of(extras))
}
