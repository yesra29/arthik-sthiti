/// Refund rules shared by the screens and the tests.
///
/// A refund is a user-classified credit. It may point at the expense it
/// refunds (`refundedTxnId`) or stand alone (unmatched). One expense can have
/// several refunds, so partial refunds need no special case.
library;

import 'exchange.dart';
import 'models.dart';

class RefundRules {
  /// Only a received credit can become a refund: not a debit, a transfer, or
  /// a row a statement excluded.
  static bool canMarkAsRefund(Txn t) =>
      t.type == TxnType.credit && !t.excludedByStatement && t.id != null;

  /// Expenses a refund can be linked to: debits other than refunds
  /// themselves, newest first, optionally on or before the refund's date.
  static List<Txn> candidateExpenses(Txn refund, Iterable<Txn> all) {
    final out = [
      for (final t in all)
        if (t.type == TxnType.debit &&
            !t.excludedByStatement &&
            t.id != null &&
            t.id != refund.id &&
            !t.date.isAfter(refund.date.add(const Duration(days: 1))))
          t,
    ]..sort((a, b) => b.date.compareTo(a.date));
    return out;
  }

  /// Refunds linked to [expense].
  static List<Txn> refundsOf(Txn expense, Iterable<Txn> all) => [
    for (final t in all)
      if (t.type == TxnType.refund &&
          expense.id != null &&
          t.refundedTxnId == expense.id)
        t,
  ]..sort((a, b) => a.date.compareTo(b.date));

  /// The expense a refund points at, or null for an unmatched refund or one
  /// whose expense no longer exists.
  static Txn? originalOf(Txn refund, Iterable<Txn> all) {
    final id = refund.refundedTxnId;
    if (refund.type != TxnType.refund || id == null) return null;
    for (final t in all) {
      if (t.id == id && t.type == TxnType.debit) return t;
    }
    return null;
  }

  static bool isUnmatched(Txn refund, Iterable<Txn> all) =>
      refund.type == TxnType.refund && originalOf(refund, all) == null;

  /// True when any refund is in another currency than [expense].
  static bool isCrossCurrency(Txn expense, Iterable<Txn> refunds) =>
      refunds.any((r) => r.currency != expense.currency);

  /// Whether [refunds] together exceed [expense]: true or false when they
  /// can be compared, null when they cannot (different currencies without a
  /// stored conversion). Same-currency amounts are compared exactly;
  /// otherwise both sides are compared in [reporting] through each
  /// transaction's own stored conversion.
  static bool? exceeds(Txn expense, Iterable<Txn> refunds, String reporting) {
    final list = refunds.toList();
    if (list.isEmpty) return false;
    if (!isCrossCurrency(expense, list)) {
      return list.fold<int>(0, (a, r) => a + r.amountMinor) >
          expense.amountMinor;
    }
    final e = Conversions.inReporting(expense, reporting);
    if (e == null) return null;
    var sum = 0;
    for (final r in list) {
      final v = Conversions.inReporting(r, reporting);
      if (v == null) return null;
      sum += v;
    }
    return sum > e;
  }
}
