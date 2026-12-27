import 'dart:convert';
import 'dart:io';

import 'package:arthiq/data/settings_repository.dart';
import 'package:arthiq/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

/// Bank email notifications: sender allowlisting, spoofing / unknown identity,
/// unrelated mail, OTP rejection and messaging-app exclusion. The case table is
/// shared with the Kotlin gates (android EmailGatesTest.kt).
GateDecision _decision(String name) =>
    GateDecision.values.firstWhere((d) => d.name == name);

void main() {
  final fixture = jsonDecode(
    File('test/fixtures/email_gate_cases.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final enabled = (fixture['enabledPackages'] as List).cast<String>();
  final senders = EmailSenderAllowlist(
    (fixture['emailSenders'] as List).cast(),
  );

  // No email app is built in: the device reports installed clients and the user
  // enables the ones they use. Gmail is an example, Samsung Email is present
  // but off, and org.example.mail stands for any other client.
  final apps = NotificationAppAllowlist([
    ...NotificationAppAllowlist.seeded().apps,
    for (final p in enabled)
      NotificationApp(
        packageName: p,
        label: p,
        kind: NotificationAppKind.email,
      ),
    const NotificationApp(
      packageName: 'com.samsung.android.email.provider',
      label: 'Samsung Email',
      kind: NotificationAppKind.email,
      enabled: false,
    ),
  ]);
  final gates = CaptureGates(
    senders: BankSenderAllowlist.seeded(),
    apps: apps,
    emailSenders: senders,
  );

  group('shared email gate cases', () {
    for (final c in (fixture['cases'] as List).cast<Map<String, dynamic>>()) {
      test(c['name'] as String, () {
        expect(
          gates.checkEmailNotification(
            packageName: c['package'] as String,
            mailtoUris: (c['uris'] as List).cast<String>(),
            body: c['body'] as String,
          ),
          _decision(c['expected'] as String),
        );
      });
    }
  });

  group('email apps are user-chosen and cannot use the plain notification gate', () {
    const good =
        'Rs.2,450.00 debited from a/c XX1234 on 12-12-25 (UPI Ref No 534012345679)';

    test('no email app is built into the allowlist', () {
      expect(
        NotificationAppAllowlist.seeded().apps.where(
          (a) => a.kind == NotificationAppKind.email,
        ),
        isEmpty,
      );
      expect(
        Settings.defaults().apps.where(
          (a) => a.kind == NotificationAppKind.email,
        ),
        isEmpty,
      );
    });

    test('an enabled email app is rejected by checkNotification', () {
      expect(
        gates.checkNotification(
          packageName: 'com.google.android.gm',
          body: good,
        ),
        GateDecision.rejectedPackage,
      );
    });

    test('a payment app cannot be sent through the email gate', () {
      expect(
        gates.checkEmailNotification(
          packageName: 'com.phonepe.app',
          mailtoUris: const ['mailto:a@hdfcbank.net'],
          body: good,
        ),
        GateDecision.rejectedPackage,
      );
    });
  });

  group('messaging apps are excluded as notification sources', () {
    const good = 'Rs.250.00 debited from a/c XX1234 (UPI Ref No 534012345679)';
    for (final pkg in MessagingApps.blocked) {
      test('$pkg is never accepted', () {
        // Even if a stored or user-added entry exists and is enabled.
        final forced = CaptureGates(
          senders: BankSenderAllowlist.seeded(),
          apps: NotificationAppAllowlist([
            NotificationApp(
              packageName: pkg,
              label: pkg,
              kind: NotificationAppKind.payment,
            ),
          ]),
        );
        expect(
          forced.checkNotification(packageName: pkg, body: good),
          GateDecision.rejectedPackage,
        );
        expect(
          forced.checkEmailNotification(
            packageName: pkg,
            mailtoUris: const ['mailto:a@hdfcbank.net'],
            body: good,
          ),
          GateDecision.rejectedPackage,
        );
      });
    }

    test('withAdded refuses a messaging app', () {
      final list = NotificationAppAllowlist.seeded().withAdded(
        const NotificationApp(
          packageName: 'com.whatsapp',
          label: 'WhatsApp',
          kind: NotificationAppKind.payment,
        ),
      );
      expect(list.apps.any((a) => a.packageName == 'com.whatsapp'), isFalse);
    });

    test('the seeded allowlist contains no messaging app', () {
      for (final a in NotificationAppAllowlist.seeded().apps) {
        expect(
          MessagingApps.isBlocked(a.packageName),
          isFalse,
          reason: a.label,
        );
      }
    });

    test(
      'Google Messages, Samsung Messages, WhatsApp, Telegram are blocked',
      () {
        for (final p in const [
          'com.google.android.apps.messaging',
          'com.samsung.android.messaging',
          'com.whatsapp',
          'org.telegram.messenger',
        ]) {
          expect(MessagingApps.blocked, contains(p));
        }
      },
    );
  });

  group('sender parsing', () {
    test('only mailto: URIs are used, display names are not', () {
      expect(
        EmailAddress.singleFromMailtoUris(const ['HDFC Bank <a@hdfcbank.net>']),
        isNull,
      );
      expect(
        EmailAddress.singleFromMailtoUris(const ['mailto:A@HDFCBank.net'])
            ?.value,
        'a@hdfcbank.net',
      );
    });

    test('allowlist entries are validated and normalised', () {
      expect(EmailSenderAllowlist.isValidEntry('HDFCBank.net'), isTrue);
      expect(EmailSenderAllowlist.isValidEntry('alerts@bank.com'), isTrue);
      for (final bad in [
        '',
        'bank',
        '*.bank.com',
        '@bank.com',
        'a b@c.com',
        'a@b',
        'a@@b.com',
        'a@bank.com,b@x.com',
        'http://bank.com',
      ]) {
        expect(EmailSenderAllowlist.isValidEntry(bad), isFalse, reason: bad);
      }
      expect(EmailSenderAllowlist(const ['  HDFCBank.NET ']).entries, {
        'hdfcbank.net',
      });
    });

    test('an empty allowlist matches nothing', () {
      final g = CaptureGates(
        senders: BankSenderAllowlist.seeded(),
        apps: apps,
        emailSenders: EmailSenderAllowlist(const []),
      );
      expect(
        g.checkEmailNotification(
          packageName: 'com.google.android.gm',
          mailtoUris: const ['mailto:a@hdfcbank.net'],
          body: 'Rs.250 debited from a/c XX1234',
        ),
        GateDecision.rejectedSender,
      );
    });
  });

  group('settings persistence', () {
    test('defaults: no email app enabled, seeded senders present', () {
      final d = Settings.defaults();
      expect(d.emailSenders, isNotEmpty);
      expect(d.apps.where((a) => a.kind == NotificationAppKind.email), isEmpty);
    });

    test('toGateConfig carries the kind and email senders', () {
      final cfg = Settings.defaults()
          .copyWith(
            apps: [
              ...Settings.defaults().apps,
              const NotificationApp(
                packageName: 'org.example.mail',
                label: 'Mail',
                kind: NotificationAppKind.email,
              ),
            ],
          )
          .toGateConfig();
      expect(cfg.apps.any((a) => a.kind == 'email'), isTrue);
      expect(cfg.emailSenders, contains('hdfcbank.net'));
    });
  });
}
