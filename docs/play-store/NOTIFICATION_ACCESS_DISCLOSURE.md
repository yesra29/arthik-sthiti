# Notification access disclosure

## Why notification access is required

Many UPI, wallet and bank apps and some banks' emails only announce a
transaction as a phone notification. Android offers no narrower permission for
reading a notification from another app, so Arthik Sthiti uses a
`NotificationListenerService` (`PaymentNotificationListener`). Android's grant is
broad (all apps' notifications can be delivered to the listener). **Arthik Sthiti's
own filtering is what limits what is actually read**, and this should be said
plainly to users and reviewers.

## Sources the user can approve

1. **Financial apps** (payment and bank apps): shown only if installed; the
   user switches each on. Defaults: Google Pay, PhonePe, Paytm, BHIM, CRED;
   bank apps HDFC, SBI, ICICI, Axis, Kotak (package names unverified). The user
   can add another app by package name.
2. **Email apps** that show bank alerts as notifications: found dynamically by
   Android's `mailto:` query; **off by default**; enabling shows
   `confirmEmailDisclosure`.
3. **Never:** Google Messages, Samsung Messages, `com.android.mms`, WhatsApp,
   Telegram, Signal, Messenger and similar messaging apps are blocked in both
   Kotlin and Dart and cannot be added. Bank SMS goes only through the SMS
   receiver.

## How notifications are processed

- A notification from an app that is not approved and switched on is dropped
  before its text is read (`findApp` null/disabled → return).
- Group summaries are skipped.
- Approved app: the text must pass the content gate (amount + debit/credit verb;
  OTP/offer/reminder/failed wording rejected). Passing text is queued with the
  package name; everything else is discarded.
- Duplicate postings are ignored by an opaque id kept 7 days.

## How bank email notifications are restricted

- The sender comes only from structured `mailto:` person URIs in the
  notification (`android.people.list`, `android.people`, sender person inside
  `android.messages`). Display names, titles and text are never trusted.
- Exactly one valid address is required; none, several or malformed means the
  notification is rejected.
- The address or its exact domain must be on the approved bank-sender list
  (sub-domains and look-alikes do not match). Seed domains are **unverified**
  and must be confirmed before release.
- The content gate additionally requires an account or reference number.
- The sender address is not stored; no inbox access, credentials or upload.
- If an email app does not expose a structured sender, **nothing is captured**
  from it. Real-device behaviour of specific email apps is **not yet verified**.

## Prominent disclosure

`confirmNotificationDisclosure` is shown before Android's notification-access
screen opens (onboarding and Settings); `confirmEmailDisclosure` before an email
app is first enabled. Both require an explicit tap.

## Revoking

Android Settings → Notifications → Notification access → Arthik Sthiti off; or switch
individual apps/senders off in Arthik Sthiti (Settings → Capture sources). Arthik Sthiti
continues to work for SMS, statements and manual entries.
