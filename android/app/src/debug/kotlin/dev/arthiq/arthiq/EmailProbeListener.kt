package dev.arthiq.arthiq

import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log

/**
 * DEBUG BUILDS ONLY, and a separate listener from the real one, so it is not
 * part of any release build. For notifications from any installed email client (found dynamically, not by name) it logs
 * the SHAPE of the payload (field names, field types, counts, and whether a
 * valid single sender URI is exposed). It never reads or prints what a field
 * contains. It captures nothing and stores nothing.
 *
 * Read the result with: adb logcat -s ArthiqEmailProbe
 */
class EmailProbeListener : NotificationListenerService() {
    override fun onNotificationPosted(sbn: StatusBarNotification) {
        // Only email clients the device itself reports (mailto: query); other apps are not inspected.
        if (sbn.packageName !in EmailAppDetector.packages(this)) return
        val extras = sbn.notification.extras ?: return
        val fields = extras.keySet().map { key ->
            @Suppress("DEPRECATION")
            val v = extras.get(key)
            val count = when (v) {
                is Collection<*> -> v.size
                is Array<*> -> v.size
                else -> null
            }
            ProbeField(key, v?.javaClass?.name ?: "null", count)
        }
        val config = GateConfigStore.load(this)
        Log.i(
            TAG,
            EmailProbeReport.build(
                sbn.packageName,
                fields,
                NotificationSenderUris.collect(extras),
            ) { config.emailSenderAllowed(it) },
        )
    }

    private companion object { const val TAG = "ArthiqEmailProbe" }
}
