# Data retention and deletion

## Retention (as implemented)

| Data | Where | How long |
|---|---|---|
| Transactions, accounts (last 4 digits), month summaries, exchange rates, settings | Drift database `arthiq` (app-private) | Until the user deletes them, clears storage or uninstalls |
| Raw capture text (`RawEvents.body`) | Drift | Kept after parsing; blanked once **processed and older than 100 days** (`rawBodyRetention`, `scrubProcessedBefore`). Runs at the end of each ingestion, so the real age can be longer; **unprocessed rows are never blanked** |
| Sender header / package name beside raw text | Drift | Not blanked; kept as long as the row |
| Native capture queue (`raw_queue`, `capture_queue.db`) | Kotlin SQLite | Row deleted once acknowledged after import |
| Duplicate-detection ids (`seen_origin`) | Native queue DB | 7 days (`SEEN_RETENTION_MS`); opaque ids, no text |
| Statement import row hashes (`ImportedRows`) | Drift | Until the linked transaction is deleted or storage cleared |
| Statement PDF and PDF password | Not stored by Arthik Sthiti | Memory only, for the duration of the import |
| OTPs and rejected messages | Not stored | n/a |

## Deletion available to users

- **One transaction:** open it → delete. Removes the row and its
  `ImportedRows` links (`DriftTxnRepository.delete`).
- **An account:** Settings → account menu → Remove. Its transactions move to
  "Other account" (they are not deleted).
- **An exchange rate:** Exchange rates page.
- **Everything:** uninstall Arthik Sthiti, or Android Settings → Apps → Arthik Sthiti →
  Storage → Clear storage. This removes the Drift database, the native queue
  database and settings preferences.

## Not available (state it honestly)

- **No in-app "delete all my data" / reset control.** Do not describe one in
  the listing, policy, Data safety form or Console.
- No way to delete only the stored raw text of a message while keeping its
  transaction, other than waiting for the 100-day blanking.
- Copies created by Android device-to-device transfer to another phone, and
  files a user keeps elsewhere (statement PDFs), are outside Arthik Sthiti's control.

## Backup behaviour

`android:allowBackup="true"` with:

- Android 11 and older (`backup_rules.xml`): everything excluded.
- Android 12+ (`data_extraction_rules.xml`): `cloud-backup` excludes everything;
  `device-transfer` **includes** the `database` and `sharedpref` domains, so a
  user-initiated phone-to-phone transfer copies the database, the capture queue
  database and settings.

## Account-deletion policy (Google)

Google's account-deletion requirement applies to apps that let users create an
account (User Data policy, "Account Deletion Requirement"). Arthik Sthiti has no
accounts, so it is not triggered; Play Console's data deletion URL question
should be answered accordingly. **NEEDS VERIFICATION in Console wording.**

## Possible product follow-up (not part of this change)

A "Delete all data" action in Settings would simplify these answers. It is a
product decision and is not implemented.
