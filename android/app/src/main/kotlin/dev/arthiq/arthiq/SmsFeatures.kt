package dev.arthiq.arthiq

import android.Manifest
import android.content.Context
import android.net.Uri

/** RECEIVE_SMS capture plus the user-triggered READ_SMS backfill. Same in every flavour. */
object SmsFeatures {
    const val available = true
    val permissions: Array<String> = arrayOf(Manifest.permission.RECEIVE_SMS, Manifest.permission.READ_SMS)

    /**
     * One-time, user-triggered. Every message goes through the same sender and
     * content gates as live SMS; rejected messages are dropped in memory.
     */
    fun backfill(ctx: Context, sinceMs: Long): Long {
        val gates = Capture.gates(ctx)
        var queued = 0L
        val cols = arrayOf("address", "body", "date", "date_sent")
        ctx.contentResolver.query(
            Uri.parse("content://sms/inbox"), cols, "date >= ?", arrayOf(sinceMs.toString()), "date ASC",
        )?.use { c ->
            while (c.moveToNext()) {
                val address = c.getString(0) ?: continue
                val body = c.getString(1) ?: continue
                if (gates.checkSms(address, body) != GateDecision.ACCEPTED) continue
                // Live capture stamps the carrier (sent) time, so prefer it here: the same
                // message then carries the same timestamp whichever way it was read.
                val sent = c.getLong(3)
                val at = if (sent > 0) sent else c.getLong(2)
                if (Capture.onGatedEvent(ctx, "sms", address, null, body, at, notify = false)) queued++
            }
        }
        if (queued > 0) Capture.nudge(ctx)
        return queued
    }
}
