import 'package:arthiq/data/app_database.dart';
import 'package:arthiq/data/drift_repositories.dart';
import 'package:arthiq/domain/domain.dart';
import 'package:arthiq/features/insights/insights_page.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

int _id = 0;
Txn t(
  TxnType type,
  int amount, {
  DateTime? date,
  String cur = 'INR',
  int? fxAmount,
  String? fxCur,
  int? refunded,
  int? id,
  int account = 1,
  int? to,
}) => Txn(
  id: id ?? ++_id + 1000,
  accountId: account,
  toAccountId: to,
  type: type,
  amountMinor: amount,
  currency: cur,
  fxAmountMinor: fxAmount,
  fxCurrency: fxCur,
  refundedTxnId: refunded,
  date: date ?? DateTime(2025, 12, 5),
  source: TxnSource.manual,
);

MonthlyTotals month(List<Txn> l, [int m = 12]) =>
    TotalsCalculator.forMonth(l, year: 2025, month: m, accounts: [hdfcAcct]);

void main() {
  group('refund accounting', () {
    test('ordinary income remains income', () {
      final r = month([t(TxnType.credit, 100000)]);
      expect(r.creditedMinor, 100000);
      expect(r.refundsMinor, 0);
    });

    test('a refund is never income', () {
      final r = month([t(TxnType.credit, 100000), t(TxnType.refund, 25000)]);
      expect(r.creditedMinor, 100000);
      expect(r.refundsMinor, 25000);
      expect(r.perAccount[1]!.of('INR').inMinor, 100000);
      expect(r.perAccount[1]!.of('INR').refundMinor, 25000);
    });

    test('full refund nets spending to zero', () {
      final r = month([t(TxnType.debit, 50000), t(TxnType.refund, 50000)]);
      expect(r.grossSpentMinor, 50000);
      expect(r.refundsMinor, 50000);
      expect(r.netSpentMinor, 0);
      expect(r.refundsExceedSpending, isFalse);
    });

    test('partial refund and several refunds on one expense', () {
      final r = month([
        t(TxnType.debit, 50000, id: 1),
        t(TxnType.refund, 10000, refunded: 1),
        t(TxnType.refund, 15000, refunded: 1),
      ]);
      expect(r.grossSpentMinor, 50000);
      expect(r.refundsMinor, 25000);
      expect(r.netSpentMinor, 25000);
    });

    test('an unmatched refund still counts as a refund', () {
      final r = month([t(TxnType.debit, 40000), t(TxnType.refund, 5000)]);
      expect(r.netSpentMinor, 35000);
    });

    test('refunds exceeding spending keep the real figures', () {
      final r = month([t(TxnType.debit, 10000), t(TxnType.refund, 30000)]);
      expect(r.grossSpentMinor, 10000);
      expect(r.refundsMinor, 30000);
      expect(r.netSpentMinor, -20000);
      expect(r.refundsExceedSpending, isTrue);
      expect(r.netMinor, 20000);
    });

    test('a refund counts in the month it was received', () {
      final spent = DateTime(2025, 11, 20), back = DateTime(2025, 12, 3);
      final all = [
        t(TxnType.debit, 50000, id: 1, date: spent),
        t(TxnType.refund, 50000, refunded: 1, date: back),
      ];
      final nov = month(all, 11), dec = month(all, 12);
      expect(nov.grossSpentMinor, 50000);
      expect(nov.refundsMinor, 0);
      expect(dec.grossSpentMinor, 0);
      expect(dec.refundsMinor, 50000);
      expect(dec.netSpentMinor, -50000);
    });

    test('cross-currency refund uses its own stored conversion', () {
      final r = month([
        t(TxnType.debit, 10000, cur: 'USD', fxAmount: 840000, fxCur: 'INR'),
        t(TxnType.refund, 4000, cur: 'USD', fxAmount: 344000, fxCur: 'INR'),
        t(TxnType.refund, 1000, cur: 'EUR'), // no conversion: reported
      ]);
      expect(r.grossSpentMinor, 840000);
      expect(r.refundsMinor, 344000);
      expect(r.unconverted['EUR'], 1);
    });

    test('transfers stay out of spending, refunds and income', () {
      final r = month([t(TxnType.transfer, 70000, to: 2)]);
      expect(r.creditedMinor, 0);
      expect(r.grossSpentMinor, 0);
      expect(r.refundsMinor, 0);
    });

    test('Home totals and Insights agree', () {
      final all = [
        t(TxnType.debit, 50000, id: 1, date: DateTime(2025, 12, 2)),
        t(TxnType.debit, 20000, date: DateTime(2025, 12, 9)),
        t(TxnType.refund, 15000, refunded: 1, date: DateTime(2025, 12, 12)),
        t(TxnType.credit, 90000),
        t(TxnType.transfer, 5000, to: 2),
      ];
      final home = month(all);
      final ins = Insights(all, DateTime(2025, 12));
      expect(ins.grossMinor, home.grossSpentMinor);
      expect(ins.refundsMinor, home.refundsMinor);
      expect(ins.netMinor, home.netSpentMinor);
    });
  });

  group('refund rules', () {
    test('only a credit can be marked as a refund', () {
      expect(RefundRules.canMarkAsRefund(t(TxnType.credit, 1)), isTrue);
      expect(RefundRules.canMarkAsRefund(t(TxnType.debit, 1)), isFalse);
      expect(RefundRules.canMarkAsRefund(t(TxnType.transfer, 1)), isFalse);
    });

    test('linked refunds above the expense are flagged, not rejected', () {
      final e = t(TxnType.debit, 10000, id: 1);
      final a = t(TxnType.refund, 6000, refunded: 1);
      final b = t(TxnType.refund, 6000, refunded: 1);
      expect(RefundRules.exceeds(e, [a], 'INR'), isFalse);
      expect(RefundRules.exceeds(e, [a, b], 'INR'), isTrue);
      expect(RefundRules.refundsOf(e, [e, a, b]), hasLength(2));
    });

    test('cross-currency comparison needs stored conversions', () {
      final e = t(
        TxnType.debit,
        10000,
        id: 1,
        cur: 'USD',
        fxAmount: 800000,
        fxCur: 'INR',
      );
      final r = t(TxnType.refund, 10000, cur: 'EUR', refunded: 1);
      expect(RefundRules.isCrossCurrency(e, [r]), isTrue);
      expect(RefundRules.exceeds(e, [r], 'INR'), isNull);
    });

    test('unmatched and linked refunds are told apart', () {
      final e = t(TxnType.debit, 100, id: 1);
      final linked = t(TxnType.refund, 50, refunded: 1);
      final loose = t(TxnType.refund, 50);
      expect(RefundRules.originalOf(linked, [e, linked]), e);
      expect(RefundRules.isUnmatched(loose, [e, loose]), isTrue);
    });

    test('a refund is never paired as a transfer', () {
      final out = t(TxnType.debit, 9900, account: 1);
      final back = t(TxnType.refund, 9900, account: 2);
      expect(TransferDetector.findPartner(out, [back]), isNull);
      final credit = t(TxnType.credit, 9900, account: 2);
      expect(TransferDetector.findPartner(out, [credit]), credit);
    });
  });

  test('a re-captured credit still matches an existing refund', () {
    final existing = Txn(
      id: 1,
      accountId: 1,
      type: TxnType.refund,
      amountMinor: 9900,
      date: DateTime(2025, 12, 5, 10),
      source: TxnSource.sms,
    );
    final incoming = existing.copyWith(
      id: null,
      type: TxnType.credit,
      source: TxnSource.notification,
      date: DateTime(2025, 12, 5, 10, 2),
    );
    expect(
      TxnMatcher.isDuplicate(
        existing: existing,
        existingOrigin: const TxnOrigin(channelKey: 'sms', isPaymentApp: false),
        incoming: incoming,
        incomingOrigin: const TxnOrigin(channelKey: 'n', isPaymentApp: true),
      ),
      isTrue,
    );
    expect(
      TxnMatcher.isDuplicate(
        existing: existing,
        existingOrigin: const TxnOrigin(channelKey: 'sms', isPaymentApp: false),
        incoming: incoming.copyWith(type: TxnType.debit),
        incomingOrigin: const TxnOrigin(channelKey: 'n', isPaymentApp: true),
      ),
      isFalse,
    );
  });

  group('refund storage', () {
    test(
      'the link survives a round trip and deleting the expense unlinks',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        final repo = DriftTxnRepository(db);
        final e = await repo.insert(
          Txn(
            accountId: 0,
            type: TxnType.debit,
            amountMinor: 1000,
            date: DateTime(2025, 12, 5),
            source: TxnSource.manual,
          ),
        );
        final r = await repo.insert(
          Txn(
            accountId: 0,
            type: TxnType.refund,
            amountMinor: 400,
            date: DateTime(2025, 12, 6),
            source: TxnSource.manual,
            refundedTxnId: e.id,
          ),
        );
        var all = await repo.between(DateTime(2025), DateTime(2026));
        expect(all.firstWhere((x) => x.id == r.id).refundedTxnId, e.id);
        await repo.delete(e.id!);
        all = await repo.between(DateTime(2025), DateTime(2026));
        expect(all.single.type, TxnType.refund);
        expect(all.single.refundedTxnId, isNull);
        await db.close();
      },
    );
  });
}
