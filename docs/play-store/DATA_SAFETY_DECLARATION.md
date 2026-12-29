# Data safety declaration (preparation only)

Nothing has been entered in Play Console. The definitions below were read on
28 Dec 2026 from Google's official pages (both read in full):

- Data safety form: https://support.google.com/googleplay/android-developer/answer/10787469
- User Data policy: https://support.google.com/googleplay/android-developer/answer/10144311

Quotes are short fragments of Google's wording. Re-read the live pages and the
Console form before answering, because the form's questions can change.

## Google's definitions that decide the answers

| Topic | Google's wording (fragment) | Page section |
|---|---|---|
| Collect | "Collect" means transmitting data from your app off a user's device. | Data collection |
| Libraries | Applies "irrespective of whether data is transmitted to you or a third-party server." So a library that transmits counts as collection. | Data collection |
| On-device only | Data "only processed locally on the user's device and not sent off device does not need to be disclosed." | Not in scope for data collection |
| Share | "Sharing" refers to transferring user data collected from your app to a third party. | Data sharing |
| Handing data to another app | You must disclose sharing "even if your app does not transmit the data off the user's device." | Data sharing |
| Ephemeral | Accessing and using data "while the data is only stored in memory". Ephemeral data still goes in the form response but is not shown publicly if it meets the standard. | Data collection |
| Permission held but unused | "You do not need to declare collection or sharing unless data is actually collected and/or shared." The permissions policy still applies. | FAQ |
| Nothing collected | "Even developers with apps that do not collect any user data must complete this form." The form and policy "can indicate that no user data is collected or shared." | Who must complete the form |
| Consistency | "Where relevant, the section must be consistent with the disclosures made in the app's privacy policy." | User Data policy |
| Responsibility | "You alone are responsible for making complete and accurate declarations." | Overview |
| SMS data type | "A user's text messages including the sender, recipients, and the content of the message." | Data types |

The page does **not** mention OS backup, phone-to-phone transfer, the SMS
permissions or notification access. For those, Google points to its separate
permissions policy.

## Every relevant data flow, checked against those definitions

| # | Flow | Leaves the device through Arthik Sthiti? | Basis |
|---|---|---|---|
| 1 | SMS received live, then queue, then local database | No | `SmsReceiver`, `Capture`, Drift; no `INTERNET` |
| 2 | SMS history import | No | `content://sms/inbox` query read in the app, same gates |
| 3 | Financial-app and email-app notification text | No | `PaymentNotificationListener`, local queue |
| 4 | Statement PDF import | No | Picked through the Android file picker, held in memory. A PDF kept in a cloud storage app is fetched by that app, not sent by Arthik Sthiti |
| 5 | Transactions, accounts, balances, settings | No | Local SQLite and SharedPreferences |
| 6 | App lock | No | `local_auth` asks Android; Arthik Sthiti receives only success or failure |
| 7 | Privacy Policy tile | Only a fixed public URL is handed to the browser. No user data | `launchUrl(kPrivacyPolicyUrl)`; the browser, not Arthik Sthiti, connects |
| 8 | Support email tile | No (copies a fixed address to the clipboard) | `Clipboard.setData` |
| 9 | Android cloud backup | No: all domains excluded | `data_extraction_rules.xml` and `backup_rules.xml` |
| 10 | Android phone-to-phone transfer (Android 12+) | **Not decided by Google's text** (see below) | `<device-transfer>` includes `database` and `sharedpref` |
| 11 | Libraries that contain network code (`http`, pdfrx remote cache, `url_launcher`) | No. Arthik Sthiti never calls them for data, and the release manifests declare no `INTERNET` permission, so they cannot connect | Merged `storeRelease` and `fullRelease` manifests checked 28 Dec 2026 |
| 12 | Export, share, sync or upload feature | None exists | No share, export or HTTP code in `lib/` |

### Flow 10 needs a decision, not an assumption

Android itself performs the transfer when the user sets up a new phone. Nothing
goes to the developer or to any third party, and Google's pages do not say how
to treat it. The reading that fits the definitions is that it is neither
"collection" (Arthik Sthiti does not transmit data off the device) nor "sharing" (no
third party receives it). That is an interpretation, not a quotation. The
privacy policy discloses the behaviour in full. Confirm the interpretation
against the Console form, and if it gives any doubt, ask Play support before
submitting.

### What the answer rests on

Under the verified definitions, flows 1 to 9, 11 and 12 collect and share
nothing, so "No data collected" and "No data shared" is the supported answer
for transmitted data. It holds only while these stay true:

- The shipped release bundle declares no `INTERNET` permission. Re-check the
  final signed bundle, not only the merged manifests.
- No SDK that transmits data (analytics, crash reporting, ads, cloud) is added.
- No export, share, sync or backup-upload feature is added.
- `data_extraction_rules.xml` keeps cloud backup excluded.

Declaring "No" does **not** remove the other obligations that apply to SMS and
notification access: the SMS permissions declaration, the in-app prominent
disclosure and affirmative consent, and a privacy policy that says the same
thing as this form.

## Mapping per Google data category

| Google category | Handled on device? | Collected (off device)? | Shared? | Stored locally | Purpose | Evidence |
|---|---|---|---|---|---|---|
| Messages: SMS or MMS | Yes: bank alerts that pass the gates | No | No | Yes: gate-passed text, blanked after 100 days once processed | App functionality | `SmsReceiver`, `SmsFeatures`, `RawEvents` |
| Messages: emails | Yes: notification text from email apps the user switches on, only from senders on the bank list | No | No | Yes, as above | App functionality | `PaymentNotificationListener`, `EmailPayload` |
| Messages: other in-app | Financial-app notification text | No | No | Yes | App functionality | `PaymentNotificationListener` |
| Financial info: user payment info | Last 4 digits of accounts only | No | No | Yes | App functionality | `Account.fromNumber`, `Accounts.last4` CHECK <= 4 |
| Financial info: purchase history, other financial info | Transactions, balances | No | No | Yes | App functionality | `Txns`, `MonthStatuses` |
| Files and docs | Statement PDF chosen in the picker | No | No | PDF not stored by Arthik Sthiti; parsed rows are | App functionality | `pickStatementPdf`, `PdfrxStatementReader` |
| Personal info (name, email, phone, user IDs) | Not collected; account nickname is user-typed | No | No | Nickname only | App functionality | `Accounts.nickname` |
| Device or other IDs | No | No | No | No | n/a | No ID APIs used |
| App info and performance (crash logs, diagnostics) | No | No | No | No | n/a | No crash SDK; no logging of message text |
| Location, contacts, calendar, photos, audio, health, browsing | No | n/a | n/a | n/a | n/a | Permissions not declared |

"Stored locally" is for the privacy policy, not for the Data safety form.

## Other form questions

- **Encrypted in transit?** No user data is transmitted. Answer per the form's
  wording for apps that collect nothing.
- **Deletion request mechanism.** Arthik Sthiti has no account and sends nothing, so
  there is nothing on our side to delete. Local data can be deleted per item,
  or all at once by uninstalling or clearing storage (see
  `DATA_RETENTION_AND_DELETION.md`). **There is no in-app erase-everything
  control, and deleting a transaction does not delete its saved raw text.** Do
  not claim otherwise.
- **At-rest encryption.** Do not claim it anywhere: Arthik Sthiti does not encrypt the
  database itself.
- **Privacy policy URL** (required): https://yesra29.github.io/arthik-sthiti/privacy-policy/
  once deployed and verified.
- **Children.** Not a children's app. Follow the target-audience answer chosen
  in Console.

## Reviewer-risk notes

- SMS and notification-listener access invite scrutiny. The policy, the in-app
  disclosures and `SMS_PERMISSION_JUSTIFICATION.md` must all say the same thing
  as this document.
- Console may ask follow-up questions for SMS or financial data. Answer them
  from `PRIVACY_IMPLEMENTATION_AUDIT.md`, not from this document's conclusion.
