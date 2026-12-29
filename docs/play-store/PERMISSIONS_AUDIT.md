# Permissions audit

Source: merged `storeRelease` manifest and `android/app/src/main/AndroidManifest.xml`.
`full` has the same permissions.

| Permission / component | Declared by | Traced use in code | Needed? | Notes |
|---|---|---|---|---|
| `RECEIVE_SMS` | App | `SmsReceiver` → `CaptureGates.checkSms` → queue | Yes, core | Restricted by Google Play policy (declaration form) |
| `READ_SMS` | App | `SmsFeatures.backfill` (user-triggered 3-month import) | Yes, core | Restricted; used only for that import |
| `BIND_NOTIFICATION_LISTENER_SERVICE` (service permission) | App | `PaymentNotificationListener` | Yes, core | User grants in Android settings; prominent disclosure shown first |
| `USE_BIOMETRIC` | App | `local_auth` for optional App lock | Optional feature | |
| `USE_FINGERPRINT` | A library (merged into the manifest; not declared by the app) | Same | Optional feature | Deprecated alias merged from library |
| `WAKE_LOCK` | WorkManager | Background drain | Infrastructure | Not used by Arthik Sthiti code directly |
| `FOREGROUND_SERVICE` | WorkManager | Library capability | Infrastructure | No Arthik Sthiti foreground service declared; **verify no foreground-service-type declaration is required for the exact bundle** |
| `RECEIVE_BOOT_COMPLETED` | WorkManager | Reschedules work after restart | Infrastructure | |
| `ACCESS_NETWORK_STATE` | WorkManager | Constraint tracking | Infrastructure | Arthik Sthiti sets no network constraint |
| `dev.arthiq.arthiq.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | AndroidX | Internal | Infrastructure | Signature-level, app-private |
| `<queries>` package entries (Google Pay, PhonePe, Paytm, BHIM, CRED, HDFC, SBI, ICICI, Axis, Kotak) | App | Show which supported apps are installed | Yes | Package names are **unverified** per project notes; no `QUERY_ALL_PACKAGES` |
| `<queries>` `SENDTO mailto:` and `PROCESS_TEXT` | App / Flutter | Find email apps dynamically; Flutter text processing | Yes | |
| `INTERNET` | **Not in release** | none | n/a | Only `profile` manifest |

Not declared (checked): `READ_CONTACTS`, location, camera, microphone,
`READ_CALL_LOG`, `SEND_SMS`, `WRITE_SMS`, `QUERY_ALL_PACKAGES`,
`MANAGE_EXTERNAL_STORAGE`, `READ_EXTERNAL_STORAGE`, accessibility services.

PDF selection uses the system picker (`ACTION_OPEN_DOCUMENT`), which needs no
storage permission.

Backup flags: `allowBackup="true"`, with the rules described in
`DATA_RETENTION_AND_DELETION.md`.
