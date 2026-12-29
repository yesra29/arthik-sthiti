# Privacy implementation audit

Audited 28 December 2026 against `main` at the time of writing (version
1.0.0+1, flavour `store`; `full` is identical in code, manifest and function).
Every row names the evidence. **Not verified on a physical device** except
where stated. Items marked **NEEDS VERIFICATION** are not proven.

Legend. Processing: *Ephemeral* = only in memory for one operation. *Local* =
processed on the device. *Retained* = written to storage and kept. *Transmitted*
= sent off the device.

## 1. Data and permission table

| Data or permission | Why it is used | Processing location | Stored? | Shared externally? |
|---|---|---|---|---|
| `RECEIVE_SMS` (live SMS) | Detect bank alerts as they arrive | Kotlin `SmsReceiver`, on device. Sender gate then content gate (`Gates.kt`) | Only gate-passed messages: sender header + full text in `raw_queue` (native), then `RawEvents` (Drift). Rejected messages are dropped, never stored | No |
| `READ_SMS` (inbox query) | User-triggered "Import last 3 months" via `content://sms/inbox` (`SmsFeatures.backfill`) | On device, same gates | Same as above, only for messages that pass | No |
| Notification access (`BIND_NOTIFICATION_LISTENER_SERVICE`) | Read alerts from user-approved financial apps | `PaymentNotificationListener`, on device. Non-allowlisted or disabled apps are dropped before text is read | Gate-passed text + package name | No |
| Email-app notifications | Bank alerts shown by an email app the user enabled | Same listener. Sender taken only from structured `mailto:` person URIs; must be on the approved-sender list; content gate requires account or reference | Gate-passed text + package name. **Sender address is not stored** (`sender = null` in `PaymentNotificationListener.kt`) | No |
| Bank statement PDF | Import transactions | Picked via `ACTION_OPEN_DOCUMENT`, bytes read into memory (max 25 MB), parsed by pdfrx/PDFium in memory | Parsed transactions, month opening/closing balances, one-way row hashes. No copy of the PDF or text by Arthik Sthiti code. Internal PDFium temp use **NEEDS VERIFICATION on device** | No |
| PDF password | Open protected PDF | Dart memory, passed to the open call once | No | No |
| Account nickname, bank, last 4 digits | Link transactions to accounts | Local | Yes (`Accounts`; `last4` has a length-4 CHECK; full number is never stored) | No |
| Transactions (amount, currency, date, type, category, merchant, note, ref no., source, FX fields) | Core record | Local | Yes (`Txns`) until the user deletes or removes the app | No |
| Raw capture text (`RawEvents.body`) | Parse once; allow re-recognition during the 3-month backfill window | Local | Yes; blanked when processed and older than 100 days, only when ingestion next runs (`rawBodyRetention`, `scrubProcessedBefore`) | No |
| Duplicate-detection ids (`seen_origin`) | Ignore repeat delivery of one notification | Local | Yes, 7 days; opaque `n|package|key|time` strings, no message text | No |
| Exchange rates | User-entered conversion | Local | Yes; never fetched online (`lib/domain/exchange.dart`) | No |
| Settings (approved apps/senders, currency, lock flag) | App behaviour | Dart (`AppSettings`) and Kotlin `SharedPreferences` `arthiq_gates` | Yes | No |
| `USE_BIOMETRIC`, `USE_FINGERPRINT` | Optional App lock via `local_auth` | Android system dialog; Arthik Sthiti sees only pass/fail | No biometric data | No |
| `WAKE_LOCK`, `FOREGROUND_SERVICE`, `RECEIVE_BOOT_COMPLETED`, `ACCESS_NETWORK_STATE` | WorkManager infrastructure (`DrainWorker`) | Library manifest merge | No personal data | No |
| `INTERNET` | **Not declared in release** (only `profile` manifest) | n/a | n/a | n/a |
| `QUERY_ALL_PACKAGES` | Not declared. `<queries>` lists specific payment/bank packages and a `mailto:` SENDTO intent | n/a | n/a | n/a |

## 2. Findings by audit area

1. **Manifests.** `main`, `debug`, `profile` reviewed. Merged `storeRelease`
   manifest lists exactly the permissions above (aapt/merged manifest in
   `build/app/intermediates/merged_manifests/storeRelease/`). `INTERNET` appears
   only in `src/profile`. Service `PaymentNotificationListener` and receiver
   `SmsReceiver` (protected by `BROADCAST_SMS`) are declared.
2. **SMS.** `SmsReceiver` and `SmsFeatures` pass every message through
   `CaptureGates.checkSms`: sender header must be a transactional header in
   `config.senders`, then the content gate (amount + debit/credit verb, and an
   OTP/offer/reminder/failure reject list; max 2000 characters).
3. **Notification listener.** Reads only apps for which `config.findApp` is
   non-null and enabled. `MessagingApps.blocked` is enforced in Kotlin and Dart.
4. **Email.** `EmailAppDetector` queries `ACTION_SENDTO mailto:`; apps start
   OFF; sender from `EmailPayload.personUris` only; fail-closed.
5. **Sender allowlisting** and **OTP filtering**: `Gates.kt`, mirrored by
   `lib/domain/gates.dart`, kept in sync by the parity corpus
   `test/fixtures/gate_parity.json`. Filtering is rule-based, so errors in both
   directions are possible.
6. **Kotlin.** No `Log.*` calls in app code (only generated plugin registrant).
   Debug-only `EmailProbeListener`/`DebugInjectReceiver` exist in the debug
   source set and are excluded from release (test in `release_rules_test.dart`).
7. **Pigeon.** `pigeons/queue_api.dart` defines `QueueItem`, `GateApp`,
   `GateConfigMessage`, `DetectedApp`, `CaptureStatus`, `PickedPdf`. It is an
   in-process bridge only; no network.
8. **WorkManager.** `DrainWorker` starts a headless Flutter engine and runs
   `ingestMain` to import the queue into Drift (30 s timeout). Declares
   WorkManager 2.10.0. No network constraint is set and none is needed.
9. **Drift SQLite.** `arthiq` database via `drift_flutter`, schema version 3,
   app-private storage. **Not encrypted by Arthik Sthiti** (no SQLCipher or other
   encryption in `lib/` or `pubspec.yaml`).
10. **PDF.** `PdfrxStatementReader` calls `PdfDocument.openData` with in-memory
    bytes. `pdfrx` sets a cache directory (`Pdfrx.cacheDirectoryPath`), used by
    the library for remote files and fonts; the `openData` path in
    pdfrx_engine 0.10.7 was read and does not write the document. **Device
    check still required.** Arthik Sthiti never deletes the original PDF because it
    never copies it.
11. **App lock.** `LockGate` + `local_auth` (`authenticate`). It gates the UI;
    it does not encrypt data.
12. **Data deletion.** Delete one transaction (`DriftTxnRepository.delete`, also
    removes its `ImportedRows` links), remove an account, delete an exchange
    rate. **No "erase all data" feature.** Uninstall or "Clear storage" remove
    everything.
13. **Backup.** `allowBackup=true` with `backup_rules.xml` (Android ≤11: exclude
    everything) and `data_extraction_rules.xml` (Android 12+: cloud backup
    excludes everything; **device-transfer includes `database` and `sharedpref`
    domains**).
14. **Third-party SDKs.** See `THIRD_PARTY_SDK_AUDIT.md`. No analytics, ads or
    crash reporting.
15. **Network.** No `INTERNET`. No `http` use in `lib/`. Transitive packages
    that contain network code (`http`, pdfrx remote-file cache, `url_launcher`)
    are not invoked by Arthik Sthiti for data transfer. The only URL Arthik Sthiti opens is
    the privacy policy page, in the user's browser.
16. **Release configuration.** R8/minify on with one keep rule for
    `WorkDatabase_Impl.<init>()`. Release signing is out of scope for this audit.

## 3. Still requires verification

- Whether PDFium or pdfrx leaves any temporary file in app cache during a
  statement import (check app cache directory after an import on a device).
- Whether common email apps expose a structured `mailto:` sender in
  notifications (probe: `docs/email-notification-capture.md`). If not, nothing is
  captured from that app.
- That the device-to-device transfer behaviour on real Android 12+ devices
  matches `data_extraction_rules.xml`.
- That no release dependency starts a network connection (the absent `INTERNET`
  permission prevents it in practice; confirm with a final merged-manifest check
  of the exact AAB).
