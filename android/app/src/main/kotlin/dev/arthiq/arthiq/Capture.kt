package dev.arthiq.arthiq

import android.content.Context
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

/**
 * Single funnel for capture sources (SMS receiver, notification listener,
 * backfill). Every source applies the gates first: only gate-passed messages
 * may reach [onGatedEvent]. The durable write happens before any best-effort
 * nudge of Dart. Nothing here logs message text.
 */
object Capture {
    @Volatile var liveApi: QueueFlutterApi? = null

    fun gates(ctx: Context) = CaptureGates(GateConfigStore.load(ctx))

    /** Returns true when a row was queued. */
    fun onGatedEvent(
        ctx: Context,
        source: String,
        sender: String?,
        packageName: String?,
        body: String,
        receivedAt: Long = System.currentTimeMillis(),
        notify: Boolean = true,
        origin: String? = null,
    ): Boolean {
        // Repeat delivery of the very same posting is dropped by its stable
        // identity. Identical text is never treated as proof of a repeat: two
        // genuine payments can read exactly alike.
        if (origin != null && !CaptureQueue.get(ctx).firstSight(origin)) return false
        CaptureQueue.get(ctx).enqueue(source, sender, packageName, body, receivedAt)
        if (notify) nudge(ctx)
        return true
    }

    /** Tell a live engine, and schedule a best-effort background drain. */
    fun nudge(ctx: Context) {
        val api = liveApi
        if (api != null) {
            CoroutineScope(Dispatchers.Main).launch {
                try { api.queueChanged() } catch (_: Exception) { /* best effort */ }
            }
        }
        DrainWorker.enqueue(ctx)
    }
}
