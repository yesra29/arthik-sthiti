package dev.arthiq.arthiq

import android.app.Notification
import android.app.Person
import android.content.ComponentName
import android.os.Build
import android.os.Bundle
import android.os.Parcelable
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * Reads notifications ONLY from allowlisted, enabled apps (payment, bank, and email
 * apps; never personal messaging apps). A notification from
 * any other app is dropped before its content is even read. Everything that
 * is read still has to pass the transaction content gate.
 */
class PaymentNotificationListener : NotificationListenerService() {

    override fun onListenerDisconnected() {
        // Ask the system to bind us again after it unbinds the listener.
        requestRebind(ComponentName(this, PaymentNotificationListener::class.java))
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val config = GateConfigStore.load(this)
        // findApp is null for personal messaging apps, whatever is configured.
        val app = config.findApp(sbn.packageName)
        if (app == null || !app.enabled) return // never read other apps
        val n = sbn.notification
        if (n.flags and Notification.FLAG_GROUP_SUMMARY != 0) return
        val extras = n.extras
        val body = (extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
            ?: extras.getCharSequence(Notification.EXTRA_TEXT))?.toString() ?: return

        val gates = CaptureGates(config)
        val decision = if (app.kind == AppKind.EMAIL) {
            // Sender identity comes ONLY from structured `mailto:` person URIs.
            // Titles, subjects and body text (display names) are never trusted.
            gates.checkEmailNotification(sbn.packageName, mailtoUris(extras), body)
        } else {
            gates.checkNotification(sbn.packageName, body)
        }
        if (decision != GateDecision.ACCEPTED) return

        Capture.onGatedEvent(
            this,
            source = "notification",
            sender = null,
            packageName = sbn.packageName,
            body = body,
            receivedAt = sbn.postTime,
            origin = NotificationIdentity.of(sbn.packageName, sbn.key, sbn.postTime),
        )
    }

    /**
     * Person URIs the notification declares (people list, messaging-style senders). Only strings
     * are collected here; [EmailAddress.singleFromMailtoUris] decides what counts.
     */
    @Suppress("DEPRECATION")
    private fun mailtoUris(extras: Bundle): List<String> {
        val out = ArrayList<String>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            extras.getParcelableArrayList<Parcelable>(Notification.EXTRA_PEOPLE_LIST)?.forEach {
                (it as? Person)?.uri?.let(out::add)
            }
            (extras.getParcelableArray(Notification.EXTRA_MESSAGES))?.forEach { m ->
                ((m as? Bundle)?.get("sender_person") as? Person)?.uri?.let(out::add)
            }
        }
        when (val legacy = extras.get(Notification.EXTRA_PEOPLE)) {
            is Array<*> -> legacy.filterIsInstance<String>().forEach(out::add)
            is ArrayList<*> -> legacy.filterIsInstance<String>().forEach(out::add)
            is String -> out.add(legacy)
        }
        return out
    }
}
