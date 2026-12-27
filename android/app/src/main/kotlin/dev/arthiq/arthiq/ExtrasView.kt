package dev.arthiq.arthiq

import android.app.Person
import android.os.Build
import android.os.Bundle
import android.os.Parcelable

/**
 * Converts a notification's extras Bundle into the plain structure [EmailPayload] reads, using
 * only standard Android types (Bundle, Person), so it behaves the same on every manufacturer's
 * Android. Strings are carried by reference but never logged here.
 */
object ExtrasView {
    private class PersonUri(override val uri: String?) : UriHolder

    @Suppress("DEPRECATION")
    fun of(extras: Bundle, depth: Int = 0): Map<String, Any?> {
        val out = HashMap<String, Any?>()
        for (key in extras.keySet()) {
            out[key] = convert(extras.get(key), depth)
        }
        return out
    }

    private fun convert(v: Any?, depth: Int): Any? = when {
        v == null -> null
        v is String || v is CharSequence -> v.toString()
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && v is Person -> PersonUri(v.uri)
        v is Bundle -> if (depth >= 3) null else of(v, depth + 1)
        v is Array<*> -> v.map { convert(it, depth) }
        v is List<*> -> v.map { convert(it, depth) }
        v is Parcelable -> null
        else -> v.javaClass.simpleName // primitives etc.: type only, no use as an identity
    }
}
