# SMS permission justification (draft for the Permissions Declaration Form)

For `READ_SMS` and `RECEIVE_SMS`. Not submitted. **Approval is at Google's
discretion and is not assumed.** The policy page
(https://support.google.com/googleplay/android-developer/answer/10208820,
fetched 28 Dec 2026) lists "SMS-based money management" (example: "apps that
track and manage budget") as a use for which Google "may provide a temporary
exception" to apps that are not the default SMS handler, "subject to Google
Play review and approval", where the permission enables critical core
functionality and "there's currently no alternative method". Eligible
permissions in that row: READ_SMS, RECEIVE_SMS (not SEND_SMS or WRITE_SMS).
If the declaration is rejected, **hold the Play release** (existing project
decision).

## Core functionality

Arthik Sthiti's purpose is an automatic, on-device record of a user's spending and
income. The only dependable, user-owned source of that is the bank's own
transaction SMS. UPI/bank app notifications cover some transactions but not
card, ATM, cheque, NEFT/IMPS or many bank credits.

## Why each permission

- **RECEIVE_SMS:** detect a transaction SMS when it arrives, including when the
  app is closed, so records are complete without the user doing anything.
- **READ_SMS:** one user-initiated action, "Import last 3 months of bank SMS",
  so a new user's history is populated. Reads `content://sms/inbox` for
  messages dated within the window. No other use.

Arthik Sthiti is not the default SMS app and does not send, write or delete messages.

## How messages are filtered (all in Kotlin, before storage)

1. **Sender gate:** the sender must be a transactional sender header on the
   configured list of bank senders. Everything else is dropped at once.
2. **Content gate:** must contain an amount and a debit/credit verb; rejected if
   it matches OTP, one-time password, verification or security code, CVV, due,
   reminder, offer, pre-approved, statement-ready, future-tense debit, payment
   request, or failed/declined wording; max 2000 characters.
3. Only messages passing both gates are stored. Rejected text is not stored or
   logged.

Limits to state honestly: rules are pattern-based and can miss or mis-keep
messages; the sender list is user-extendable.

## Data handling statements (all verified, see audit)

- Processed on device; no `INTERNET` permission; nothing uploaded, shared or sold.
- Kept: gate-passed text and sender header (text blanked after 100 days once
  processed), plus the transaction fields derived from it.
- OTPs and personal messages are not stored.
- Not used for ads, analytics, profiling, research or any other purpose.

## Prominent disclosure and consent

In-app dialog `confirmSmsDisclosure` (`lib/features/consent/capture_disclosure.dart`)
appears immediately before the runtime permission request, in onboarding and
in Settings, requires an explicit tap, and is not auto-dismissed. Wording:
"Arthik Sthiti reads your bank SMS ... Only messages from recognised bank senders that
contain a transaction are kept ... OTPs and personal messages are never stored
... Nothing is uploaded, shared or sold ... You can turn it off any time in
Android settings."

## Demo video (to record on a device, not yet done)

Onboarding disclosure → permission prompt → a test bank SMS becomes a
transaction → an OTP SMS is ignored → revoking the permission in Android
settings.

## Alternatives considered (to explain "no alternative method")

Notification capture and statement import are also supported, but do not cover
all bank SMS-only alerts. SMS User Consent / Retriever APIs are for one-time
codes, not transaction messages.
