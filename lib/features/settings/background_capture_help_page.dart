import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../ui/theme.dart';

/// Optional, read-only guidance. Nothing here requests a permission or
/// changes a phone setting; the user makes each change in Android's own
/// settings. Menu names differ between Android versions and Samsung One UI
/// releases, so each step says where to look rather than promising an exact
/// path.
class BackgroundCaptureHelpPage extends StatelessWidget {
  const BackgroundCaptureHelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Background capture help')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 32.h),
        children: [
          const _Para(
            'Arthik Sthiti reads payment notifications and bank SMS on this phone '
            'only. If a payment is missing, one of the three things below may '
            'be the reason. None of them is required to use the app, and '
            'Arthik Sthiti never changes them for you.',
          ),
          const SectionTitle('1. Notification access'),
          const _Steps(
            [
              'Open Android Settings and search for "Device & app notifications" '
                  '(on Samsung: Settings > Notifications > Advanced settings).',
              'Choose Arthik Sthiti and switch it on.',
              'If the switch is greyed out after installing from a file '
                  'instead of Google Play, open Settings > Apps > Arthik Sthiti, tap '
                  'the ⋮ menu and choose "Allow restricted settings", then '
                  'try again. Android 13 and newer only.',
            ],
            note: 'Needed for payment-app notifications. Without it only SMS can be captured.',
          ),
          const SectionTitle('2. SMS permission'),
          const _Steps(
            [
              'Open Settings > Apps > Arthik Sthiti > Permissions.',
              'Choose SMS and allow it.',
            ],
            note:
                'Needed for bank SMS. Only messages from bank-style senders '
                'that look like transactions are kept; one-time passwords are '
                'never stored.',
          ),
          const SectionTitle('3. Battery restrictions (Samsung)'),
          const _Steps(
            [
              'Open Settings > Apps > Arthik Sthiti > Battery and choose '
                  '"Unrestricted", or "Optimised" if you prefer. "Restricted" '
                  'can stop Arthik Sthiti from working in the background.',
              'Open Settings > Battery (or Battery and device care) > '
                  'Background usage limits. If Arthik Sthiti is listed under '
                  '"Sleeping apps" or "Deep sleeping apps", remove it.',
              'Turn off "Auto-disable unused apps" for Arthik Sthiti, in Settings > '
                  'Apps > Arthik Sthiti, if that switch is present.',
            ],
            note:
                'Optional. On Android versions before 12 or on other phone '
                'makers these screens are named differently.',
          ),
          const SectionTitle('What to expect'),
          const _Para(
            'Even with these settings, Android may delay or stop background '
            'work to save battery, after a restart, or if you force-stop the '
            'app. Arthik Sthiti cannot promise uninterrupted capture.',
          ),
          const _Para(
            'Bank SMS received while Arthik Sthiti could not run can be recovered: '
            'Settings > "Import last 3 months of bank SMS". A notification '
            'that was missed cannot be recovered, but you can add that '
            'payment by hand or import your bank statement (PDF).',
          ),
        ],
      ),
    );
  }
}

class _Para extends StatelessWidget {
  const _Para(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 10.h),
    child: Text(text, style: TextStyle(fontSize: 14.sp, height: 1.4)),
  );
}

class _Steps extends StatelessWidget {
  const _Steps(this.steps, {this.note});
  final List<String> steps;
  final String? note;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, s) in steps.indexed)
            Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: Text(
                '${i + 1}. $s',
                style: TextStyle(fontSize: 14.sp, height: 1.4),
              ),
            ),
          if (note != null)
            Text(
              note!,
              style: TextStyle(fontSize: 13.sp, color: mutedGreen, height: 1.4),
            ),
        ],
      ),
    ),
  );
}
