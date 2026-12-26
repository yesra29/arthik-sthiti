package dev.arthiq.arthiq

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper

/**
 * Kotlin-owned durable queue of gate-passed captures. It lives in its own
 * file and never opens or creates the Drift database, so Drift keeps sole
 * ownership of that schema and its migrations.
 */
class CaptureQueue private constructor(ctx: Context) :
    SQLiteOpenHelper(ctx.applicationContext, "capture_queue.db", null, 2) {

    override fun onConfigure(db: SQLiteDatabase) {
        db.enableWriteAheadLogging()
    }

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            "CREATE TABLE raw_queue(" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "source TEXT NOT NULL, sender TEXT, package_name TEXT, " +
                "body TEXT NOT NULL, received_at INTEGER NOT NULL)"
        )
        createSeen(db)
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        if (oldVersion < 2) createSeen(db)
    }

    // Identities of captures already queued, kept after the queue row is
    // acked so a repeated delivery of the same posting is still recognised.
    // Holds opaque identity strings only, never message text.
    private fun createSeen(db: SQLiteDatabase) {
        db.execSQL("CREATE TABLE IF NOT EXISTS seen_origin(origin TEXT PRIMARY KEY, at INTEGER NOT NULL)")
    }

    /**
     * True the first time [origin] is seen, false for a repeat delivery.
     * Entries older than [SEEN_RETENTION_MS] are forgotten.
     */
    fun firstSight(origin: String, now: Long = System.currentTimeMillis()): Boolean {
        val db = writableDatabase
        db.delete("seen_origin", "at < ?", arrayOf((now - SEEN_RETENTION_MS).toString()))
        val row = db.insertWithOnConflict(
            "seen_origin", null,
            ContentValues().apply { put("origin", origin); put("at", now) },
            SQLiteDatabase.CONFLICT_IGNORE,
        )
        return row != -1L
    }

    fun enqueue(
        source: String,
        sender: String?,
        packageName: String?,
        body: String,
        receivedAt: Long = System.currentTimeMillis(),
    ): Long =
        writableDatabase.insert("raw_queue", null, ContentValues().apply {
            put("source", source)
            put("sender", sender)
            put("package_name", packageName)
            put("body", body)
            put("received_at", receivedAt)
        })

    fun fetch(limit: Int): List<QueueItem> {
        val out = ArrayList<QueueItem>()
        readableDatabase.rawQuery(
            "SELECT id,source,sender,package_name,body,received_at FROM raw_queue ORDER BY id LIMIT ?",
            arrayOf(limit.toString())
        ).use {
            while (it.moveToNext()) {
                out.add(
                    QueueItem(
                        id = it.getLong(0),
                        source = it.getString(1),
                        sender = it.getString(2),
                        packageName = it.getString(3),
                        body = it.getString(4),
                        receivedAt = it.getLong(5),
                    )
                )
            }
        }
        return out
    }

    fun ack(ids: List<Long>) {
        val db = writableDatabase
        db.beginTransaction()
        try {
            for (id in ids) db.delete("raw_queue", "id=?", arrayOf(id.toString()))
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }

    fun pending(): Long =
        readableDatabase.rawQuery("SELECT COUNT(*) FROM raw_queue", null).use {
            it.moveToFirst(); it.getLong(0)
        }

    companion object {
        const val SEEN_RETENTION_MS = 7L * 24 * 60 * 60 * 1000
        @Volatile private var inst: CaptureQueue? = null
        fun get(ctx: Context): CaptureQueue =
            inst ?: synchronized(this) { inst ?: CaptureQueue(ctx).also { inst = it } }
    }
}
