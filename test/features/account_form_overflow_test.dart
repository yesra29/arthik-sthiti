import 'package:arthiq/domain/currency.dart';
import 'package:arthiq/features/accounts/account_form.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regression: the "Account currency" (and bank) dropdown overflowed when the
/// selected item's text was wider than the field, e.g. on a narrow phone, with
/// a large system font, or with a long currency name selected.
void main() {
  testWidgets(
    'add-account dialog has no overflow on a narrow, large-font phone',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(1.5),
            ),
            child: MaterialApp(
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: TextButton(
                    onPressed: () => showAccountForm(ctx),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Select the currency with the longest label, then the longest bank.
      final longest = Currency.all.reduce(
        (a, b) =>
            '${a.code} · ${a.name}'.length >= '${b.code} · ${b.name}'.length
            ? a
            : b,
      );
      await tester.ensureVisible(find.byKey(const Key('account-currency')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account-currency')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final item = find.text('${longest.code} · ${longest.name}');
      await tester.scrollUntilVisible(
        item,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(item.last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
