# Real-device test plan: Samsung Android phone

**Status of every test below: NOT YET RUN on a physical device.** Until you run
them, the only evidence for the app is automated: Dart and Kotlin unit/widget
tests, release builds, and inspection of the built manifests. Nothing here may
be described as "device-verified" until you record a result in section 15.

## 0. Ground rules

- Use your own accounts. Small real payments (INR 1 to 10) are enough.
- Never paste real SMS text, account numbers or statements into bug reports or
  screenshots you share. Black them out, or describe the message instead.
- Build under test: record **flavour** (`store` = `dev.arthiq.arthiq`, `full` =
  `dev.arthiq.arthiq.full`), version, Android/One UI version and phone model.
- Both flavours must behave identically; run sections 3 to 8 on `full` first
  (it installs side by side with `store`), then repeat T-SMS-01 and T-NOT-01 on
  `store` to confirm parity.
- A test **passes** only if every "Expected" line holds. Any "Fail if" line is a
  defect: stop, capture the evidence, and note the test id.

### Evidence you can collect without a computer
Screenshot or screen-record (swipe down > Screen recorder) the result screens.
Keep the time visible. Note the clock time of each action.

### Evidence with a computer (optional, recommended)
USB debugging on (Settings > About phone > Software information > tap Build
number 7 times; then Settings > Developer options > USB debugging), `adb`
installed, then:

```bash
adb logcat -c                      # clear before a test
adb logcat -d > logcat.txt         # save after it
adb shell dumpsys jobscheduler | grep -A8 dev.arthiq     # WorkManager jobs
adb shell dumpsys notification | grep -i arthiq          # listener binding
adb shell dumpsys deviceidle | head -30                  # Doze state
```

Search `logcat.txt` for the **amount, the merchant, the account digits and the
message text you used**. None of them may appear (see T-PRIV-01).

## 1. Install and permissions on a Samsung phone (read first)

1. **Sideloaded APK:** allow "Install unknown apps" for your file manager or
   browser. Google Play Protect may warn about an unknown app: choose "Install
   anyway" (it is your own build).
2. **Restricted settings (Android 13+, One UI 5+).** A sideloaded app is
   blocked from Notification access and may be blocked from SMS permission
   until you allow it: Settings > Apps > Arthik Sthiti > top-right (three dots) >
   **Allow restricted settings**, then grant the permission. If the toggle is
   greyed out, this is why. Note whether you had to do this (it will not apply
   to a Play install).
3. **Notification access:** Settings > Notifications > Advanced settings >
   Device & app notifications (wording varies by One UI version) > Arthik Sthiti.
4. **Samsung Messages / Google Messages:** note which is your default SMS app.
   Arthik Sthiti must work with either.
5. Do **not** change battery settings yet. T-BAT tests start from the default.

## 2. Test data you can create safely

- **Real bank SMS and payment-app notification:** make a UPI payment of INR 1 to
  yourself or a friend from an account Arthik Sthiti knows. This produces a real bank
  SMS (debit) and a notification from the payment app. Receive INR 1 for a
  credit.
- **Account setup in Arthik Sthiti first:** add the account with the right last 4
  digits and bank before testing capture.
- **No real SMS available for a case?** Use a **debug build** (`flutter run
  --flavor full` or `flutter build apk --debug --flavor full`) and inject a
  synthetic bank SMS, where the gates still apply:

```bash
adb shell am broadcast -a dev.arthiq.arthiq.DEBUG_INJECT \
  -n dev.arthiq.arthiq.full/dev.arthiq.arthiq.DebugInjectReceiver \
  --es body "Rs.250.00 debited from a/c XX1234 on 12-12-25 to VPA shop@fakebank (UPI Ref No 534012345679)"
```

  Injection exists only in debug builds. A release build cannot be injected;
  use real messages there. Sender headers cannot be spoofed from a normal phone.

## 3. SMS capture

### T-SMS-01 Live debit SMS (app running)
1. Open Arthik Sthiti. Pay INR 1 by UPI from an added account.
2. Wait for the bank SMS. Return to Arthik Sthiti.

Expected: one new debit of INR 1.00 on the right account, no prompt asking you
to confirm it, category/merchant plausible, within about 1 minute of the SMS.
Fail if: nothing appears after 5 minutes; wrong account; two transactions;
the amount differs.
Evidence: screenshot of the transaction detail; time of SMS vs time shown.

### T-SMS-02 Live SMS with the app swiped away
1. Recent apps > swipe Arthik Sthiti away (do not Force stop).
2. Trigger a debit. Do not open Arthik Sthiti for 5 minutes.
3. Open Arthik Sthiti.

Expected: the transaction is there, and Settings > "Waiting to process" is 0
(or drops to 0 within seconds of opening).
Fail if: the transaction is missing; the "Waiting to process" count stays above
0 after 1 minute.
Evidence: screenshots before and after; `dumpsys jobscheduler` (optional).

### T-SMS-03 Credit SMS
Receive INR 1. Expected: credit of INR 1.00 counted as income. Fail if it is
recorded as spending.

### T-SMS-04 Messages that must NOT be captured
Cause or find each: an OTP SMS from your bank (e.g. login), a promotional bank
SMS, a "payment due" reminder, a failed/declined payment, an SMS from an
ordinary phone number that contains "Rs 500 debited".
Expected: **no transaction** for any of them; no OTP digits appear anywhere in
the app.
Fail if: any appears as a transaction, or an OTP is visible in any screen.
Evidence: transactions list screenshot after each.

### T-SMS-05 SMS permission denied
Deny SMS permission when asked (or revoke it in Settings > Apps > Arthik Sthiti >
Permissions). Expected: app still opens; manual add works; Settings shows SMS
capture as not granted; notification capture still works. Fail if: crash or a
nag loop.

### T-SMS-06 Messaging-app notifications are ignored
With notification access on, receive a bank SMS while Samsung/Google Messages
shows a notification. Expected: exactly one transaction (from the SMS), none
from the messaging-app notification. Fail if two transactions or a transaction
that appears only through the Messages notification.

## 4. Notification capture

### T-NOT-01 Payment app notification
Grant notification access (disclosure screen first). Pay INR 1 in an allow-listed
payment app (Google Pay, PhonePe, Paytm, BHIM, CRED). Expected: the payment is
captured; when the bank SMS also arrives it **merges into the same
transaction** (T-DUP-01), merchant name preferred from the app.
Fail if: nothing captured; the notification text is stored for an app that is
not allow-listed.

### T-NOT-02 Non-listed app is not read
Receive a notification from an app not in the list (e.g. a chat app message
containing "Rs 100 debited"). Expected: no transaction.

### T-NOT-03 Access revoked / re-granted
Turn Arthik Sthiti's notification access off in system settings. Expected: Arthik Sthiti
Settings shows access disabled. Turn it back on: capture resumes without
restarting the phone. Fail if the listener never reconnects.

### T-NOT-04 Bank app notification
If you use an allow-listed bank app (HDFC, SBI YONO, iMobile, Axis, Kotak),
make a payment and confirm capture as in T-NOT-01.

## 5. Historical SMS backfill

### T-BF-01 First backfill
Settings > "Import last 3 months of bank SMS".
Expected: a message such as "Queued N messages"; shortly after, transactions
appear dated with the **original SMS dates** (not today); only transactions
(no OTP/promo) are added; totals plausible. Count N against a manual count of
bank debit/credit SMS in your inbox for a sample week.
Fail if: dates are all today; OTPs or promos imported; the app freezes for more
than 30 seconds; crash.
Evidence: screenshots of the snackbar and a month list; your manual count.

### T-BF-02 Backfill twice
Run T-BF-01 again immediately.
Expected: **no new transactions**, no doubled totals (a re-read of the same
message is recognised).
Fail if: any count increases. This is the most important backfill test.

### T-BF-03 Backfill after live capture
Make a payment (T-SMS-01) first, then run the backfill.
Expected: the live transaction is still a single transaction.
Fail if: it now appears twice.

### T-BF-04 Messages older than 3 months are not imported.

## 6. Duplicate handling

### T-DUP-01 SMS + payment-app notification = one transaction
Pay INR 1 in a payment app. Expected: one transaction (not two) once both the
notification and the bank SMS have arrived; it carries the merchant from the app
and the account from the SMS.

### T-DUP-02 Two real, identical payments
Pay INR 1 to the same payee twice, with separate bank SMS. Expected: two
transactions. Fail if merged into one. Then repeat with a payment app that
posts a notification only (turn SMS permission off first, or use an app whose
bank SMS you do not receive) and pay INR 1 to the same payee twice **within
two minutes**. Expected: two transactions, each with its own notification.
Fail if only one appears. Arthik Sthiti no longer treats identical notification text
as proof of a repeat.
Evidence: Transactions list screenshot (amounts and times visible).

### T-DUP-03 Re-posted notification
Some apps update or re-post a notification for one payment. Expected: a
reference-bearing notification (one that carries a UPI reference or account
digits) stays one transaction. A re-post with no reference may now appear
twice; record which app did this and whether the second posting was a real
second payment. This is an observation, not an automatic failure: the app
cannot tell a re-post from a genuine repeat without a reference.
Evidence: screenshot of both rows and the app name.

### T-DUP-04 Manual vs captured
Add a manual INR 1 transaction, then make a real INR 1 payment at about the
same time. Note what happens (manual entries are not merged automatically);
record it as an observation, not a failure.

## 7. Transfers and refunds

### T-XFER-01 Transfer between your own accounts
Add two accounts (A and B). Move INR 1 from A to B by UPI/IMPS. Expected: a
single **transfer** A -> B; excluded from both income and spending totals.
Fail if it counts as spend plus income, or leaves a lone debit and a lone
credit.

### T-XFER-02 Credit-card bill payment
Pay your credit card bill (any amount you choose) from a bank account.
Observation only: record whether Arthik Sthiti treats it as spending (expected: debit)
and whether the card's credit SMS appears. Do not fail the test on this.

### T-REF-01 A refund is never classified automatically
Get a small refund (or ask a friend to send you INR 1 back for a payment you
made). Expected: the credit appears as an ordinary **Credit** and counts as
income. Arthik Sthiti must not label it a refund by itself, whatever the SMS or
notification says.

### T-REF-02 Mark a credit as a refund (unmatched)
Open that credit, tap **Mark as refund**, choose "Not sure / leave unmatched".
Expected: the pill reads "Refund · not income"; Home income falls by that
amount; Home shows a "Spent · Refunds · Net spent" line; the detail page says
"Unmatched". "Not a refund" turns it back into a credit.

### T-REF-03 Link to the original expense
Mark a credit as a refund and pick the original purchase. Expected: the refund
shows the original (tap opens it); the expense shows "Refunds on this expense".

### T-REF-04 Partial and multiple refunds
Link two partial refunds to one expense. Expected: both listed on the expense;
no warning while their total is at or below the expense.

### T-REF-05 Refunds above the expense
Link refunds adding up to more than the expense. Expected: a warning on both
screens, nothing rejected or changed.

### T-REF-06 Refund in a later month
Refund an expense from last month. Expected: gross spending of last month is
unchanged; the refund reduces the month it was received in. If refunds exceed
spending, Home says "Net refunded ... (refunds exceed spending this month)"
instead of showing 0.

### T-REF-07 Cross-currency refund
Link a refund in another currency to an expense. Expected: each keeps its own
amount; a note explains conversion differences; with no stored rate the
comparison is reported as impossible, not guessed.

### T-REF-08 Consistency and persistence
Compare Home, Insights and the Transactions list (filter Type = Refund) for the
month. Expected: gross, refunds and net agree. Close and reopen the app, and
reboot the phone: links and totals are unchanged. Deleting the original expense
leaves the refund as unmatched.

## 8. WorkManager and background execution

### T-BG-01 Background import with app closed
Swipe Arthik Sthiti away. Trigger a debit (SMS). Keep the screen off for 2 minutes. Do
not open the app. Then check via Settings > Battery (Arthik Sthiti background usage)
or, with adb, `dumpsys jobscheduler`.
Expected: the job `arthiq-drain` ran or is scheduled; opening the app shows the
transaction with "Waiting to process" at 0.
Fail if: the app crashed in the background (look for a crash notification);
the queue is stuck above 0 after opening.

### T-BG-02 Headless engine does not crash
With adb, `adb logcat -d | grep -iE "FATAL|AndroidRuntime|arthiq"` after T-BG-01.
Expected: no FATAL EXCEPTION for `dev.arthiq.arthiq*`.

### T-BG-03 Foreground and background import together
Receive an SMS while the app is open and in the foreground. Expected: one
transaction, no duplicate, no error message.

### T-BG-04 Interrupted import
Receive three SMS in quick succession, then immediately swipe the app away.
Open it later. Expected: three transactions, no duplicates, no missing ones.

## 9. Reboot recovery

### T-REB-01 Data survives restart
Note the transaction count and a total. Restart the phone, open Arthik Sthiti.
Expected: identical data; app lock (if enabled) asks for authentication.

### T-REB-02 Capture without opening the app after reboot
Restart the phone. **Do not open Arthik Sthiti.** Receive a debit SMS. Wait 5 minutes,
then open Arthik Sthiti.
Expected: the transaction is present.
Fail if: missing. Then check whether notification access is still enabled
(T-NOT-03) and report.

### T-REB-03 Force stop
Settings > Apps > Arthik Sthiti > Force stop. Receive a debit SMS. Open Arthik Sthiti.
Expected by Android design: **the SMS received while force-stopped is not
delivered** to Arthik Sthiti; the app runs normally afterwards and later messages are
captured. This is a platform limit, not a defect. Record what happened.

## 10. Battery optimisation restrictions (Samsung)

Samsung may put unused apps to sleep. Test the default first, then the
restricted states, then the recommended one.

| Step | Setting (Settings > Battery > Background usage limits) |
|---|---|
| B0 | Defaults. Note whether "Put unused apps to sleep" is on. |
| B1 | Add Arthik Sthiti to "Sleeping apps". |
| B2 | Add Arthik Sthiti to "Deep sleeping apps". |
| B3 | Remove it from both and set it to "Never sleeping apps". |
| B4 | Settings > Apps > Arthik Sthiti > Battery: choose "Restricted", then "Unrestricted". |

For each step: swipe the app away, wait 15 minutes with the screen off (longer,
e.g. overnight, is better), trigger one debit SMS, then wait 5 minutes and open
Arthik Sthiti.

Record per step: captured at all (SMS)? imported before opening (check
"Waiting to process" on opening: 0 right away means the background worker ran)?
notification capture still working?
Expected on B0 and B3/B4-unrestricted: captured; the pending queue drains.
On B1 to B2 and "Restricted": SMS must still be **queued** (a manifest receiver
is allowed to run); if the import waits until you open the app, that is
acceptable, but a **lost** message is a defect. Notification capture may stop
under deep sleep; record it and what recovers it.
Evidence: screenshots of each setting; a table of results.

Then write the instruction the app should show users for their phone (for
example "set Arthik Sthiti to Unrestricted battery use"), based on what worked.

## 11. PDF picker and statement import

You need real statements; do this only on your own. They are never uploaded.

### T-PDF-01 Picker
Settings > Statements > Import bank statement (PDF) > Choose PDF.
Expected: the Samsung system document picker (My Files) opens; no storage
permission prompt; you can pick from Downloads and from Drive/Google Photos
locations.

### T-PDF-02 A text statement from each bank you hold
Pick a statement (HDFC, ICICI, SBI, Axis or Kotak, whichever you have).
Expected: a preview with bank, period, row count and reconciliation line. Count
the rows in the PDF by hand for one page; compare with the app. The
reconciliation difference should be 0.00, or the app should say it differs.
Importing then shows "N added". **The parsers have only been tested on synthetic
layouts**: a rejection ("not supported") or a wrong row count is a **finding to
report**, not a surprise. Record the bank, the statement type (savings, credit
card, PDF vs. app export) and what failed (never send the statement itself).

### T-PDF-03 Account and currency
The account auto-selects by last 4 digits when it matches; otherwise Import is
disabled until you pick or add one. If the statement does not state a currency,
Import stays disabled until you confirm it.

### T-PDF-04 Re-import
Import the same statement again. Expected: "0 new", all rows "already
imported"; totals unchanged.

### T-PDF-05 Merge with captured SMS
Import a statement that covers days you already captured by SMS.
Expected: matching rows are counted as "matched to captured transactions" and no
duplicate appears; the SMS transactions become verified.
Fail if: each row exists twice.

### T-PDF-06 Possible duplicates
A statement row that matches a transaction you added by hand is listed as a
possible duplicate, unchecked. Importing without ticking skips it.

### T-PDF-07 Password-protected PDF
Pick a protected statement. Expected: password dialog; wrong password gives
"That password did not work"; the right one opens it; Cancel leaves nothing
imported. **This path has never run with a real encrypted PDF**: report any
failure, including with AES-256 files.

### T-PDF-08 Scanned or image-only PDF
Pick a photo-of-paper statement (or a PDF made from a photo). Expected: a clear
"scanned / cannot be read" message, nothing imported, "Choose another PDF"
works.

### T-PDF-09 Other failures
Pick a non-statement PDF (a bill), a corrupt file, and a PDF over 25 MB.
Expected: a clear message each time; no crash; nothing imported.

### T-PDF-10 No leftovers
After each import or failure: Settings > Apps > Arthik Sthiti > Storage shows "Cache"
near zero; My Files > Android > data > (may be restricted). With adb:
`adb shell run-as dev.arthiq.arthiq.full find . -name "*.pdf"` (debug builds
only) should return nothing. The original PDF in Downloads is yours to keep;
Arthik Sthiti only reads it.

### T-PDF-11 Large statement
Import a statement with 200 or more rows. Expected: completes in well under
a minute, UI not frozen.

### T-PDF-12 Statement whose table heading wraps onto two lines
Only if one of your real statements prints headings like "Withdrawal" over
"Amt.". Import it. Expected: either every row is read with the right debit,
credit and balance columns (compare the total debits, total credits and the
closing balance in the preview with the printed statement), or Arthik Sthiti says the
headings "could not be matched to columns with confidence" and imports nothing
from that page. Fail if rows import with money in the wrong column, or credits
and debits swapped. Do not treat success on one statement as proof for that
bank. Evidence: preview screenshot next to the statement's totals, with names
and account numbers hidden.

## 11a. Shortcuts and help screens

### T-UI-01 Statement import shortcut
On Home, under "Recent transactions", tap the upload icon. Expected: the same
statement import screen as Settings > Import bank statement (PDF). Back returns
to Home.

### T-UI-02 Background capture help
Settings > Capture sources > Background capture help. Expected: three separate
sections (notification access, SMS permission, battery restrictions), no
permission prompt appears just by opening it, and the wording matches the
menus on your phone. Note any menu name that differs on your One UI version.

## 12. Currency conversion and missing exchange rates

### T-FX-01 Foreign transaction without a rate
Add a manual transaction in USD (or import a foreign card SMS if you have one).
Expected: shows the original USD amount; totals show it as **unconverted** and
do not include it in the INR total; no crash.

### T-FX-02 Add a manual rate
Settings > Exchange rates > Add rate: 1 USD = a rate you choose, dated on or
before the transaction. Expected: the transaction now shows the converted amount
and the rate/date/"manual" on its detail page; totals include it. Check by hand:
amount x rate, rounded to the nearest paisa.

### T-FX-03 Stability
Add a second, different rate dated later. Expected: the earlier transaction's
stored conversion does **not** change; a new transaction after that date uses
the new rate.

### T-FX-04 Rate dated after the transaction
Add a rate dated after a foreign transaction. Expected: it stays unconverted.

### T-FX-05 Change preferred currency
Change the preferred currency and back. Expected: totals recompute in the
chosen currency from your rates; original amounts never change; missing rates
reported as unconverted.

### T-FX-06 Ambiguous symbol
Receive/add an SMS containing a bare "$" amount (debug injection works).
Expected: kept with an unknown currency and a prompt to confirm; **excluded
from totals until confirmed**.

### T-FX-07 Airplane mode
Turn on airplane mode and repeat T-FX-02 and T-PDF-02. Expected: everything
works (the app needs no network).

## 13. Data persistence and app restart

### T-PERS-01 Kill and reopen
Swipe the app away, reopen. Expected: all transactions, accounts, rates and
settings still present.

### T-PERS-02 Update over the top
Install a newer build of the same flavour over the old one (do not uninstall).
Expected: data intact, app opens, no migration crash.

### T-PERS-03 Edits survive
Edit a transaction's merchant and category, restart. Expected: edits persist,
and a later merge from SMS/statement does not overwrite your edits.

### T-PERS-04 App lock
Enable app lock. Expected: it prompts after returning from the background;
captures still arrive while locked.

### T-PERS-05 Uninstall
Uninstall; reinstall. Expected: a clean first run (no data); nothing left in
Downloads from Arthik Sthiti.

## 14. Privacy checks

### T-PRIV-01 Logs contain no financial content
After running the above with adb attached, search `logcat.txt` for: amounts you
used, merchant names, account last-4 digits, UPI refs, the statement
password, and OTP digits. Expected: none present.

### T-PRIV-02 No network
Settings > Connections > Data usage > Mobile data usage > Arthik Sthiti (or Apps >
Arthik Sthiti > Mobile data) shows **0 bytes** after a day of use. On a debug
install `adb shell dumpsys package dev.arthiq.arthiq.full | grep -i INTERNET`
should print nothing for a release build.

### T-PRIV-03 Only allowed apps are read
Notification access is used only for the listed payment and bank apps. Try a
chat message; it must not appear anywhere.

## 15. Results

Fill one row per test.

| Test | Date | Flavour | Pass / Fail / N/A | Notes + evidence file |
|---|---|---|---|---|
| T-SMS-01 | | | | |

Report back with: phone model, One UI and Android version, flavour, the failing
test ids, the exact time of each failure and the screenshots (with financial
details blacked out). If a bank statement fails to parse, say which bank, the
account type and what the preview showed; **do not send the PDF**.

Do not call a feature "verified on device" until its tests above are marked Pass.

## Bank email notifications (manual; needs a real device)

Result of the code review: whether each email app exposes a verifiable sender
address in its notification is **not confirmed**. The gate reads the sender
only from structured `mailto:` person URIs and rejects everything else, so an
app that does not provide one captures nothing (it fails closed).

### T-EML-01 Sender exposure per email app
With a debug build, enable the debug email probe and run `adb logcat -s ArthiqEmailProbe` (see docs/email-notification-capture.md); `singleValidMailtoSender=true` means the app exposes a usable sender. Then enable one email app in Settings > Approved bank email notifications. Send
yourself a mail from an address on the list (or add your own test address) and
check whether Arthik Sthiti captures it. If nothing is captured, that app does not
expose the sender address; record the app and version. Do not weaken the gate.

### T-EML-02 Display-name spoof is ignored
From a different address, send a mail whose display name is a bank's name.
Expected: not captured.

### T-EML-03 Personal / promotional / OTP mail from an approved sender
Expected: not captured (content gate), and no transaction is created.

### T-EML-04 Messaging apps
Send an SMS-style bank message through Google Messages / WhatsApp. Expected:
nothing captured by notification; bank SMS is captured only by SMS capture.

### T-EML-05 Default off
After a fresh install, every email app toggle is off and the notification
disclosure for email appears before the first toggle is turned on.
