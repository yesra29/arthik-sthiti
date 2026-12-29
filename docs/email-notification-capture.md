# Bank email notification capture

A third, opt-in capture source next to bank SMS and payment/bank-app
notifications. Nothing here is specific to a manufacturer or an email app.

## How it works

1. **Discovery.** The device is asked which installed apps handle a `mailto:`
   `SENDTO` intent (standard package-visibility query in the manifest). Those
   are offered in Settings > Approved bank email notifications. No email app
   is named in code; Gmail, Samsung Email and any other client are treated the
   same. Messaging apps and Arthik Sthiti itself are excluded.
2. **Opt-in.** Every detected app starts OFF. Turning one on shows a disclosure
   and stores it as an email-kind app.
3. **Standard API only.** Notifications arrive through the existing
   `NotificationListenerService`. A notification from a package that is not on
   the stored allowlist is dropped without its content being read.
4. **Sender identity.** Read only from structured person fields:
   `android.people.list` (Person URIs), legacy `android.people`, and
   `sender_person` in `android.messages(.historic)`. Only `mailto:` URIs count.
   Titles, subjects, body text and display names are never used.
   `android.messagingUser` is the device owner (the recipient) and is ignored.
5. **Allowlist.** Exactly one valid address must be found and it must equal an
   approved address, or its domain must equal an approved domain. Sub-domains,
   look-alike and non-ASCII domains do not match. No address, several different
   addresses or any malformed one: rejected, never guessed.
6. **Content.** The normal transaction gate, plus an account number or
   reference is always required. OTPs, offers, reminders, statements and
   failed transactions are rejected.
7. **Privacy.** Only the notification text is read. No inbox access, no
   account or credentials, no network (`INTERNET` is not declared).

The gate logic lives in `Gates.kt` / `gates.dart`; payload parsing in
`EmailPayload.kt` (pure, tested on the JVM with fixtures).

## What is and is not verified

- Verified by automated tests: sender allowlisting, spoofing and unknown
  identity, unrelated mail, OTP rejection, messaging-app exclusion, and
  20 payload shapes (`test/fixtures/email_payload_cases.json`) incl. modern
  Person list, legacy string array, MessagingStyle, contact-lookup-only,
  title/text-only and malformed data.
- **Not verified on any device.** Whether a given email app puts a `mailto:`
  person URI in its notifications is decided by that app and is not
  documented by Android. If an app does not, its notifications are rejected
  (fail closed); nothing will be captured from it.

## Limitations

- **Email app.** Support depends on the app exposing a `mailto:` person URI.
  Apps that show only a display name, or a contact-lookup URI when the sender
  is a saved contact, capture nothing. This cannot be fixed without trusting
  display names, which Arthik Sthiti will not do.
- **Spoofing.** The address is the From header the app reports. Arthik Sthiti cannot
  check SPF/DKIM from a notification. The content gate and the allowlist limit
  the effect to a wrong entry in the user's own local data.
- **Android version.** `Person` URIs (`android.people.list`, `sender_person`)
  exist from Android 9 (API 28); on Android 7-8 only the legacy
  `android.people` string extra can carry an address. Android 13+ requires
  nothing extra for listeners already granted notification access. Grouped
  and summary notifications are skipped, so a bundled stack of mails may not
  be read until expanded or posted individually.
- **Manufacturer.** Only standard APIs are used. OEM battery managers
  (Samsung, OPPO, vivo, Xiaomi, OnePlus) can still stop the listener or delay
  background processing; see Background capture help. Some OEM email apps use
  private notification channels or stripped extras: they simply capture
  nothing.
- **Detection.** An email client that does not register for `mailto:` is not
  offered. A browser or other app that handles `mailto:` may be listed; it
  does nothing unless the user turns it on and it posts notifications with an
  approved sender.
- **Seeded senders** are public bank domains and are unverified; confirm them
  against real alert emails.

## Diagnostic (debug builds only)

`EmailProbeListener` (debug source set; never in release) logs, for any
detected email client, only field names Android itself defines, field type
names, element counts, and booleans such as `singleValidMailtoSender`. Unknown
field names are counted, not printed. It never reads titles, text or URI
values. Enable "Arthik Sthiti email probe (debug)" in notification access, then run:

```
adb logcat -s ArthiqEmailProbe
```
