# Arthik Sthiti Privacy Policy

**Effective date:** 28 December 2026
**Application:** Arthik Sthiti for Android
**Contact:** fyesra0@gmail.com

## 1. Introduction

Arthik Sthiti is a personal spending tracker for Android. It builds a record of your
spending and income from bank alerts that arrive on your phone and from bank
statement PDFs that you choose to import. Arthik Sthiti is designed to keep that
record on your phone.

This Privacy Policy explains what Arthik Sthiti accesses, what it stores, how long it
stores it, and the choices available to you. It describes how Arthik Sthiti 1.0.0
works. If you notice anything here that does not match how the app behaves,
please let us know at the contact address in section 20.

## 2. Scope of This Policy

### The app

This policy applies to the Arthik Sthiti Android app. Arthik Sthiti has no account, no
sign-in and no Arthik Sthiti server. We do not receive your transactions, messages,
notifications, statements or any other content from the app.

### This page

This page has no login, sets no cookies of its own and contains no analytics or
advertising. It is hosted on GitHub Pages. Like any web host, GitHub may
process technical data, such as your IP address, when you visit. We do not
control or receive that data; please see GitHub's own privacy statement.

## 3. Information Arthik Sthiti Accesses

### Information from your phone

Arthik Sthiti accesses the following, only for the purposes described in this policy:

- **Bank SMS messages**, through the Android SMS permissions, to find bank
  transaction alerts.
- **Notifications from financial apps that you approve**, through Android's
  notification access, to find payment alerts.
- **Notifications from email apps that you switch on**, only when the sender is
  on Arthik Sthiti's list of bank email addresses and domains (a short built-in
  starting list that you can edit in Settings), to find bank transaction
  alerts.
- **Bank statement PDFs that you pick**, to read their transactions.
- **Information you enter yourself**, such as account nicknames, the last four
  digits of an account number, categories, notes, exchange rates and settings.
- **Your device's screen lock or biometrics**, only if you turn on App lock, to
  ask Android to confirm it is you.

### Information Arthik Sthiti does not access

Arthik Sthiti does not access your contacts, location, photos, camera, microphone,
call log or the contents of your email inbox.

### Where processing happens

All of this information is processed on your phone. Arthik Sthiti does not send it
anywhere (see section 14).

## 4. SMS Permissions and Bank Transaction Detection

### Permissions requested

Arthik Sthiti requests two Android permissions: **RECEIVE_SMS** and **READ_SMS**. It
is not your default SMS app, and it does not send, write or delete messages.

### Automatic capture (RECEIVE_SMS)

When an SMS arrives, Arthik Sthiti first checks the sender. Only senders on Arthik Sthiti's
list of recognised bank sender names go any further; every other message is
dropped immediately, without being read for content or stored. For a message
from a recognised sender, Arthik Sthiti then checks that it looks like a debit or
credit alert, and rejects one-time passwords (OTPs), promotions and other
non-transaction text. Only a message that passes both checks is saved. This
happens in the background, even when the app is closed.

### SMS history import (READ_SMS)

If you choose "Import last 3 months of bank SMS" in Settings, Arthik Sthiti reads your
SMS inbox for messages from the last three months (92 days) and applies the
same two checks to each one. Messages that fail are discarded and are not
stored. This happens only when you start the import.

### How messages are checked

The checks are rule-based. They look for patterns such as an amount, a debit or
credit word, and an account or reference, and they reject words typical of
OTPs, offers and reminders. They are not perfect: a genuine alert can
occasionally be missed, and an unusual message can occasionally be kept that
should not have been. You can delete any transaction.

### What is created from a message

A message that passes the checks is used to create a transaction: the amount,
the date, whether the money came in or went out, a merchant or person if the
message names one, a reference number if present, and the last four digits of
an account if present. The message text and the sender name are also kept for
a limited time (see section 11).

### Turning SMS capture off

You can turn SMS capture off at any time by removing the SMS permission in
Android settings. Arthik Sthiti continues to work with its other sources.

## 5. Financial App Notification Access

Arthik Sthiti uses Android's notification access to notice payment alerts from
financial apps, such as UPI and bank apps.

### Which apps are read

Arthik Sthiti shows the supported financial apps that are installed on your phone, and
you switch on the ones you want. You can also add an app by its package name.
Notifications from any app that is not on the list and switched on are ignored
before their text is read. Messaging apps, such as Google Messages, Samsung
Messages, WhatsApp and Telegram, are blocked and cannot be added.

### What is processed

For an approved app, Arthik Sthiti reads the notification text and checks that it is a
debit or credit alert, rejecting OTPs and non-transaction text. If it passes,
Arthik Sthiti keeps the text and the name of the app that posted it. Otherwise, the
notification is dropped.

### The scope of Android's notification access

Android's notification access is broad by design: once you grant it, Android
makes notifications from all apps available to Arthik Sthiti. It is Arthik Sthiti's own
filtering that limits what is actually read, so the protection depends on that
filtering working correctly.

### Your control

You can switch each app off in Arthik Sthiti, or revoke notification access entirely
in Android settings.

## 6. Bank Email Notification Processing

Arthik Sthiti can capture bank transaction alerts that your email app shows as phone
notifications. Arthik Sthiti does not log in to your email, open your inbox, ask for
your email address or password, or synchronise or download email.

### Off by default

Arthik Sthiti finds the email apps on your phone using Android's standard
email-sending query. None is switched on until you choose it and agree to a
disclosure.

### Listed bank senders only

Arthik Sthiti identifies the sender from the sender details that the email app
attaches to its notification. It does not rely on the display name or the text
of the notification, which can be faked. If the sender cannot be established
reliably, or is not on the bank-sender list (which you can edit in Settings),
the notification is ignored without its text being used.

### Transaction alerts only

A notification from a listed sender is also checked to be a debit or credit
alert with an account or reference. OTPs, promotions and personal email are
rejected.

### What is kept

The notification text and the name of the email app are kept for a limited time
(see section 11). The sender's email address is used to decide whether to
accept the notification and is not stored with it.

### Compatibility

Whether an email app provides the sender details that Arthik Sthiti needs depends on
that app and on your Android version. Where it does not, Arthik Sthiti captures
nothing from that app.

## 7. Financial Information and Transaction Records

Arthik Sthiti's records, kept on your phone, include:

- **Transactions:** amount, currency, date, type (credit, debit, transfer or
  refund), category, merchant or person, note, reference number, where it came
  from (SMS, notification, email, statement or manual entry), and whether you
  edited or verified it.
- **Foreign-currency details** that you enter or confirm, including exchange
  rates you type in. Arthik Sthiti does not look up exchange rates online.
- **Month summaries** from imported statements (opening and closing balances).
- **Settings,** such as your preferred currency, approved apps and senders, and
  whether App lock is on.

This is personal financial information. It is stored only on your phone.

## 8. Account Information

When you add an account, Arthik Sthiti asks for a nickname, an optional bank, and an
account number or at least its last four digits. **Only the last four digits
are stored.** Arthik Sthiti does not store the full number you type. Where a message
contains the last four digits, they are used to link the transaction to the
right account.

## 9. PDF Statement Imports

### How an import works

When you choose "Import bank statement (PDF)":

1. Android's file picker opens, and you select one PDF. Arthik Sthiti receives only
   that file's contents, up to 25 MB.
2. The contents are held in your phone's memory while Arthik Sthiti reads them.
   Arthik Sthiti's own import process does not save a copy of the PDF or its
   extracted text. The PDF-reading component may handle data separately; see
   'The original file' below.
3. If the PDF is password-protected, Arthik Sthiti asks you for the password and uses
   it once to open the file on your phone. The password is not saved.
4. Arthik Sthiti reads the text in the PDF on your phone and works out the
   transactions. It does not read scanned images, and it does not upload
   anything.
5. You see a preview and decide what to import.

### What is saved

Imported transactions are saved to your records. Arthik Sthiti also saves month
opening and closing balances, and a one-way code for each imported row so that
importing the same statement again does not create duplicates. These codes
contain no description, amount or date.

### The original file

Arthik Sthiti makes no copy of your PDF, so it has none to delete: **the original file
stays where you keep it,** and you manage it yourself.

Arthik Sthiti reads PDFs with a third-party PDF-reading component. Our review of that
component found no sign that it writes your statement to storage, but we have
not yet been able to confirm this on a real Android device. We therefore do not
promise that no temporary data is ever created while a PDF is open.

## 10. Local Data Storage

### Where your data is stored

Your records are kept in a database in Arthik Sthiti's private storage on your phone.
Arthik Sthiti also keeps a short-term holding store, where incoming messages and
notifications wait until they are saved, and a small file of settings.

### Encryption

**Arthik Sthiti does not encrypt this database itself.** Protection comes from:

- Android's app sandbox, which stops other apps from reading Arthik Sthiti's private
  storage on a normal, unmodified device; and
- your device's own storage encryption and screen lock, where your phone has
  them turned on. Most current Android phones encrypt storage by default, but
  this depends on your device and settings, and we do not control it.

These measures do not protect your data on a phone that is rooted, compromised
or unlocked in someone else's hands, or against someone who can obtain the
phone's data by other means. App lock (see section 15) asks Android to confirm
it is you before showing the app; it is a screen gate and does not encrypt the
data.

### Backup and device transfer

Arthik Sthiti excludes its data from Android's cloud backup (Google Drive backup). On
Android 12 and later, Arthik Sthiti allows its database, holding store and settings to
move in a direct phone-to-phone transfer that you start between your own
devices. If you use such a transfer, Android creates a copy of that data on the
new phone. On Android 11 and earlier, Arthik Sthiti excludes its data from backup
altogether.

## 11. Data Retention

- **Transactions, accounts, month summaries, exchange rates and settings** are
  kept on your phone until you delete them or remove the app.
- **Message and notification text** is kept after Arthik Sthiti has read it, then
  blanked once it is more than **100 days** old. The text is blanked only when
  Arthik Sthiti next processes captured items after that point, so the actual time may
  be longer. Until text has been processed, it is kept. The sender name or app
  name saved alongside it is not blanked.
- **Items waiting in the holding store** are removed as soon as they have been
  saved to your records.
- **Technical markers** that stop the same notification being saved twice are
  kept for 7 days. They contain no message text.
- **Statement import codes** are kept so that importing the same statement
  again does not create duplicates.
- **Not kept:** OTP messages and messages that fail the checks are not stored.
  Statement PDFs and their passwords are not stored by Arthik Sthiti.

## 12. Data Deletion

Arthik Sthiti has **no single "delete all my data" button**, and it has no account to
delete. You can:

- delete an individual transaction (open it and delete);
- remove an account in Settings (its transactions move to "Other");
- delete a stored exchange rate; or
- **delete everything** by uninstalling Arthik Sthiti, or by going to Android Settings
  > Apps > Arthik Sthiti > Storage and choosing "Clear storage" (wording varies by
  device). This removes the database, holding store and settings from the
  phone.

### Limits of deletion

Not every item can be deleted individually. The saved message or notification
text behind a transaction is kept separately from the transaction itself:
**deleting a transaction does not delete that saved text.** The text is blanked
only by the automatic 100-day process described in section 11 (the sender name
or app name beside it is not blanked), or removed together with everything else
by clearing Arthik Sthiti's storage or uninstalling.

If you transferred your data to another phone, that copy is separate and must
be removed there. Because we hold none of your data, we cannot delete it on
your behalf.

## 13. Data Sharing and Third-Party Services

Arthik Sthiti does not send your personal financial data to its own servers or to any
third-party service, and it does not sell personal information. The only way
your records can reach another device is a phone-to-phone transfer that you
start yourself, as described in section 10. The app contains no analytics,
advertising, crash-reporting or cloud services. It uses open-source components
for storage, PDF reading, background work and device authentication; none of
them can send data off your phone (see section 14).

When you open this policy from the app, Android opens your web browser, and
your browser contacts this page's host. That connection is made by your
browser, not by Arthik Sthiti, and Arthik Sthiti sends no data with it.

Arthik Sthiti 1.0.0 has no in-app feature for exporting or sending your records to
another person or service.

## 14. Network Communication

The released Arthik Sthiti app does not request Android's internet permission, so it
cannot make network connections of its own. It does not fetch exchange rates,
check for updates or contact any server. Updates are delivered through Google
Play.

The app does hold a related permission that lets Android tell it whether the
phone is online. Android's background-work component requires it; Arthik Sthiti does
not use it to send or receive anything. Test builds that are not distributed to
users may differ.

## 15. Security Practices

- SMS and notifications are filtered before anything is saved. Unwanted
  messages are dropped, not stored.
- Message text is not written to logs.
- An optional App lock asks for your fingerprint, face or screen lock when the
  app opens or returns from the background. It does not encrypt your data.
- Arthik Sthiti's database is **not** encrypted by Arthik Sthiti (see section 10).

No method of storage is perfectly secure, and we do not claim that Arthik Sthiti
protects against every threat. Keep your phone updated and locked.

## 16. Permissions and Your Controls

| Permission or access | What it is for | How to turn it off |
|---|---|---|
| Receive SMS (RECEIVE_SMS) | Detect bank alerts as they arrive | Android Settings > Apps > Arthik Sthiti > Permissions |
| Read SMS (READ_SMS) | The last-3-months history import that you start (live alerts use RECEIVE_SMS) | Same |
| Notification access | Detect alerts from financial apps and email apps you approve | Android Settings > Notifications > Notification access, or switch apps off in Arthik Sthiti |
| Biometrics / screen lock (USE_BIOMETRIC, USE_FINGERPRINT) | Optional App lock | Switch App lock off in Settings |
| Background work (WAKE_LOCK, FOREGROUND_SERVICE, RECEIVE_BOOT_COMPLETED, ACCESS_NETWORK_STATE) | Added by Android's background-work component so that captured alerts can be saved after they arrive; none reads personal data | Android battery and app settings |

Android decides whether each permission is granted, and Arthik Sthiti reads only what
Android grants. If you deny a permission, the rest of Arthik Sthiti still works: you
can enter transactions by hand or import statements.

## 17. Children's Privacy

Arthik Sthiti is not directed to children, and we do not knowingly collect personal
information from children.

## 18. International Users

Arthik Sthiti works on your phone and has no servers, so the app does not send your
information to any server of ours or to servers in other countries. If you use
Android's direct phone-to-phone transfer, a copy of your data may move to your
new device, as explained in section 10. It is available wherever Google Play
distributes it. Local privacy laws may give you rights; because we hold none of
your data, requests about data on your phone are answered by the controls
described in sections 12 and 16. You are welcome to write to us at the contact
address.

## 19. Changes to This Policy

If Arthik Sthiti's handling of data changes, we will update this page and its
effective date before or when the change is released and, where a change
affects permissions or what Arthik Sthiti reads, show a new in-app disclosure. The
current version is always available at
https://yesra29.github.io/arthik-sthiti/privacy-policy/.

## 20. Contact Us

For questions about this policy or how Arthik Sthiti handles information, contact:

**Email:** fyesra0@gmail.com
