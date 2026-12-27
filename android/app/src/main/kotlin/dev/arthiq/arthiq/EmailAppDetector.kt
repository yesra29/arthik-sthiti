package dev.arthiq.arthiq

import android.content.Context
import android.content.Intent
import android.net.Uri

/**
 * Finds installed email clients the standard Android way: apps that can handle a `mailto:`
 * SENDTO intent. No package list, no manufacturer-specific code, so it works the same on
 * Samsung, OPPO, vivo, Xiaomi, OnePlus, Pixel and others. Personal messaging apps and this app
 * are excluded. Detection only offers a choice in Settings; nothing is read until the user
 * turns an app on.
 */
object EmailAppDetector {
    fun detect(ctx: Context): List<Pair<String, String>> {
        val pm = ctx.packageManager
        return pm.queryIntentActivities(Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:")), 0)
            .map { it.activityInfo.packageName to it.loadLabel(pm).toString() }
            .filter { (pkg, _) -> pkg != ctx.packageName && !MessagingApps.isBlocked(pkg) }
            .distinctBy { it.first }
            .sortedBy { it.second.lowercase() }
    }

    fun packages(ctx: Context): Set<String> = detect(ctx).map { it.first }.toSet()
}
