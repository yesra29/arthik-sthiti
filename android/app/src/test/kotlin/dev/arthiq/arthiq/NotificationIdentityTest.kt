package dev.arthiq.arthiq

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Test

class NotificationIdentityTest {
    private val key = "0|com.bank.app|42|null|10123"

    @Test
    fun sameDeliveryHasSameIdentity() {
        assertEquals(
            NotificationIdentity.of("com.bank.app", key, 1_000L),
            NotificationIdentity.of("com.bank.app", key, 1_000L),
        )
    }

    @Test
    fun laterPostingWithSameKeyIsDistinct() {
        assertNotEquals(
            NotificationIdentity.of("com.bank.app", key, 1_000L),
            NotificationIdentity.of("com.bank.app", key, 61_000L),
        )
    }

    @Test
    fun differentKeyOrPackageIsDistinct() {
        val base = NotificationIdentity.of("com.bank.app", key, 1_000L)
        assertNotEquals(base, NotificationIdentity.of("com.bank.app", "0|com.bank.app|43|null|10123", 1_000L))
        assertNotEquals(base, NotificationIdentity.of("com.other", key, 1_000L))
    }
}
