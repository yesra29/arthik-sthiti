import 'package:arthiq/data/app_database.dart';
import 'package:arthiq/data/drift_repositories.dart';
import 'package:arthiq/domain/models.dart';
import 'package:arthiq/features/transactions/txn_detail_page.dart';
import 'package:arthiq/state/providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;
  late DriftTxnRepository repo;

  Txn mk(TxnType type, int amount, {int? refunded}) => Txn(
    accountId: 0,
    type: type,
    amountMinor: amount,
    date: DateTime(2026, 3, 5),
    merchant: type == TxnType.debit ? 'Shoe Shop' : 'Shoe Shop refund',
    source: TxnSource.manual,
    refundedTxnId: refunded,
  );

  Future<void> show(WidgetTester tester, Txn t) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(home: TxnDetailPage(txn: t)),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  Future<void> finish(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(() => db.close().timeout(const Duration(seconds: 5)));
  }

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftTxnRepository(db);
  });

  testWidgets('a credit offers Mark as refund; a debit does not', (t) async {
    final credit = await t.runAsync(() => repo.insert(mk(TxnType.credit, 500)));
    await show(t, credit!);
    expect(find.byKey(const Key('mark-refund')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    final debit = await t.runAsync(() => repo.insert(mk(TxnType.debit, 500)));
    await show(t, debit!);
    expect(find.byKey(const Key('mark-refund')), findsNothing);
    await finish(t);
  });

  testWidgets('marking a credit as a refund is manual and can stay unmatched', (
    t,
  ) async {
    final credit = (await t.runAsync(
      () => repo.insert(mk(TxnType.credit, 500)),
    ))!;
    await show(t, credit);
    await t.tap(find.byKey(const Key('mark-refund')));
    await t.pump();
    await t.pump();
    await t.tap(find.byKey(const Key('pick-none')));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(Duration(milliseconds: 20)));
      await t.pump();
    }
    final all = (await t.runAsync(
      () => repo.between(DateTime(2026), DateTime(2027)),
    ))!;
    expect(all.single.type, TxnType.refund);
    expect(all.single.refundedTxnId, isNull);
    await finish(t);
  });

  testWidgets('a linked refund shows its original, and the expense lists it', (
    t,
  ) async {
    final e = (await t.runAsync(() => repo.insert(mk(TxnType.debit, 1000))))!;
    final r = (await t.runAsync(
      () => repo.insert(mk(TxnType.refund, 400, refunded: e.id)),
    ))!;
    await show(t, r);
    expect(find.byKey(const Key('refund-original')), findsOneWidget);
    expect(find.byKey(const Key('refund-unmatched')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await show(t, e);
    expect(find.byKey(Key('expense-refund-${r.id}')), findsOneWidget);
    expect(find.byKey(const Key('refund-exceeds')), findsNothing);
    await finish(t);
  });

  testWidgets('refunds above the expense warn and change nothing', (t) async {
    final e = (await t.runAsync(() => repo.insert(mk(TxnType.debit, 1000))))!;
    await t.runAsync(
      () => repo.insert(mk(TxnType.refund, 700, refunded: e.id)),
    );
    await t.runAsync(
      () => repo.insert(mk(TxnType.refund, 700, refunded: e.id)),
    );
    await show(t, e);
    expect(find.byKey(const Key('refund-exceeds')), findsOneWidget);
    final all = (await t.runAsync(
      () => repo.between(DateTime(2026), DateTime(2027)),
    ))!;
    expect(all.where((x) => x.type == TxnType.refund), hasLength(2));
    await finish(t);
  });

  testWidgets('an unlinked refund is labelled unmatched', (t) async {
    final r = (await t.runAsync(() => repo.insert(mk(TxnType.refund, 400))))!;
    await show(t, r);
    expect(find.byKey(const Key('refund-unmatched')), findsOneWidget);
    await finish(t);
  });
}
