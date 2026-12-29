# Security overview

What is implemented, and what is not. No statement here is a guarantee.

## Implemented

- **Minimal exposure.** No `INTERNET` permission in release builds, no backend,
  no analytics/ads/crash SDKs. Data cannot be sent off the device by the app.
- **Filter before store.** Sender and content gates run in Kotlin before any
  write; rejected SMS and notifications are dropped, not queued. OTP, offer,
  reminder and failure wording is rejected.
- **Least notification access.** Non-approved apps are dropped before their text
  is read; messaging apps are hard-blocked in Kotlin and Dart.
- **Sender integrity for email.** Structured sender only, exactly one valid
  `mailto:` address, exact allowlist match, fail-closed.
- **No message text in logs.** No `Log.*` calls in app code; the debug-only email
  probe logs field names and counts, never content, and is excluded from
  release builds (test enforced).
- **Masking.** Only the last 4 digits of an account are stored (schema CHECK).
- **PDF handling.** Bytes held in memory; size capped at 25 MB; passwords not
  stored; no OCR; nothing uploaded.
- **Backup exclusion.** Cloud backup excluded for all data.
- **App lock (optional).** `local_auth` prompts for biometrics or the screen lock
  on open and on return from background; if the phone has no screen lock, the
  app asks the user to set one first.
- **Release hygiene.** R8 enabled. Release signing is outside the scope of this document.

## Not implemented (do not claim)

- **No database encryption by Arthik Sthiti.** The Drift SQLite file and the native
  queue database are plain SQLite in app-private storage. Protection is the
  Android app sandbox plus device storage encryption and screen lock, if the
  device enables them. Neither helps on a rooted/compromised device or when the
  phone is unlocked in another person's hands.
- App lock does **not** encrypt data and is a UI gate only.
- No integrity protection or tamper detection on the database.
- Device-to-device transfer copies the plain database to the new phone.
- No in-app erase-all-data action.
- Gates are rule-based and can miss genuine alerts or keep an odd message.
- Message text remains in the database until the 100-day blanking runs.
