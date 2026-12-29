import 'package:arthiq/data/app_database.dart';
import 'package:arthiq/features/settings/privacy_links.dart';
import 'package:arthiq/features/settings/settings_page.dart';
import 'package:arthiq/state/providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_queue.dart';

class _Opener implements UrlOpener {
  _Opener(this.result);
  final bool result;
  final opened = <String>[];
  @override
  Future<bool> open(String url) async {
    opened.add(url);
    return result;
  }
}

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await t.pump();
    }
  }

  Future<void> show(WidgetTester tester, _Opener opener) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          queueApiProvider.overrideWithValue(FakeQueue()),
          urlOpenerProvider.overrideWithValue(opener),
        ],
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => const MaterialApp(home: SettingsPage()),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> scrollTo(WidgetTester t, Finder f) async {
    await t.scrollUntilVisible(
      f,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pump();
  }

  Future<void> finish(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(() => db.close().timeout(const Duration(seconds: 5)));
  }

  test('the policy URL is exactly the published one', () {
    expect(
      kPrivacyPolicyUrl,
      'https://yesra29.github.io/arthik-sthiti/privacy-policy/',
    );
    expect(kSupportEmail, 'fyesra0@gmail.com');
  });

  testWidgets('Privacy Policy tile shows its subtitle and opens the URL', (
    tester,
  ) async {
    final opener = _Opener(true);
    await show(tester, opener);
    final tile = find.byKey(const Key('privacy-policy'));
    await scrollTo(tester, tile);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(
      find.text(
        'Read how Arthik Sthiti accesses, processes and protects your information.',
      ),
      findsOneWidget,
    );
    await tester.tap(tile);
    await settle(tester);
    expect(opener.opened, [kPrivacyPolicyUrl]);
    expect(find.textContaining('Could not open'), findsNothing);
    await finish(tester);
  });

  testWidgets('a link that cannot be opened shows the address instead', (
    tester,
  ) async {
    final opener = _Opener(false);
    await show(tester, opener);
    final tile = find.byKey(const Key('privacy-policy'));
    await scrollTo(tester, tile);
    await tester.tap(tile);
    await settle(tester);
    expect(find.textContaining(kPrivacyPolicyUrl), findsOneWidget);
    await finish(tester);
  });

  testWidgets('Support tile shows the address and copies it', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await show(tester, _Opener(true));
    final tile = find.byKey(const Key('support-contact'));
    await scrollTo(tester, tile);
    expect(find.textContaining('fyesra0@gmail.com'), findsOneWidget);
    await tester.tap(tile);
    await settle(tester);
    expect(copied, 'fyesra0@gmail.com');
    expect(find.text('Email address copied'), findsOneWidget);
    await finish(tester);
  });
}
