import 'currency.dart';
import 'exchange.dart';
import 'models.dart';

/// Credits and debits in one currency.
class CurrencyTotals {
  /// Ordinary credits only; refunds are never income.
  int inMinor = 0;

  /// Gross spending: every debit.
  int outMinor = 0;

  /// Refunds received.
  int refundMinor = 0;

  /// Gross spending minus refunds. Negative when more came back than went
  /// out; the figure is kept as it is, not floored.
  int get netOutMinor => outMinor - refundMinor;
}

/// An account's totals, kept per transaction currency: amounts of different
/// currencies are never added together.
class AccountTotals {
  final Map<String, CurrencyTotals> byCurrency = {};

  CurrencyTotals of(String currency) =>
      byCurrency[currency] ?? CurrencyTotals();

  CurrencyTotals _slot(String currency) =>
      byCurrency.putIfAbsent(currency, CurrencyTotals.new);

  /// Currencies with activity, [first] listed first.
  List<String> currencies({String? first}) {
    final keys = byCurrency.keys.toList()..sort();
    if (first != null && keys.remove(first)) keys.insert(0, first);
    return keys;
  }
}

class MonthlyTotals {
  MonthlyTotals({
    required this.reporting,
    required this.creditedMinor,
    required this.grossSpentMinor,
    required this.refundsMinor,
    required this.perAccount,
    required this.unconverted,
    required this.unconfirmed,
  });

  /// Currency of every consolidated figure below.
  final String reporting;

  /// Income: ordinary credits only. Refunds are not included.
  final int creditedMinor;

  /// Gross spending: all debits.
  final int grossSpentMinor;

  /// Refunds received this month, whichever month the expense was in.
  final int refundsMinor;

  /// Gross spending minus refunds. Negative when refunds exceed spending;
  /// callers show that as it is (see [refundsExceedSpending]).
  int get netSpentMinor => grossSpentMinor - refundsMinor;
  bool get refundsExceedSpending => refundsMinor > grossSpentMinor;

  /// Income minus net spending.
  int get netMinor => creditedMinor - netSpentMinor;

  /// Keyed by account id.
  final Map<int, AccountTotals> perAccount;

  /// Transactions left out of the consolidated figures because no exchange
  /// rate is stored for them, by their currency.
  final Map<String, int> unconverted;

  /// Transactions left out because their currency is still unconfirmed.
  final int unconfirmed;

  /// True when the consolidated figures leave something out.
  bool get isPartial => unconverted.isNotEmpty || unconfirmed > 0;
}

class TotalsCalculator {
  /// Totals for one calendar month. Transfers and `excludedByStatement` rows
  /// never count as income or spend. Every real account gets an entry; the
  /// Other account only when it has activity.
  ///
  /// The consolidated figures are in [reporting]; a transaction in another
  /// currency counts only through its stored conversion and is otherwise
  /// reported in [MonthlyTotals.unconverted]. Account totals keep each
  /// transaction's own currency.
  static MonthlyTotals forMonth(
    Iterable<Txn> txns, {
    required int year,
    required int month,
    required Iterable<Account> accounts,
    String reporting = kDefaultCurrency,
  }) {
    final per = <int, AccountTotals>{
      for (final a in accounts)
        if (!a.isOther) a.id: AccountTotals(),
    };
    var credited = 0;
    var spent = 0;
    var refunded = 0;
    var unconfirmed = 0;
    final unconverted = <String, int>{};
    for (final t in txns) {
      if (t.date.year != year || t.date.month != month) continue;
      if (t.excludedByStatement || t.type == TxnType.transfer) continue;
      final a = per.putIfAbsent(t.accountId, AccountTotals.new);
      final slot = a._slot(t.currency);
      switch (t.type) {
        case TxnType.credit:
          slot.inMinor += t.amountMinor;
        case TxnType.refund:
          slot.refundMinor += t.amountMinor;
        case TxnType.debit:
          slot.outMinor += t.amountMinor;
        case TxnType.transfer:
          break;
      }
      if (t.currencyUnconfirmed) {
        unconfirmed++;
        continue;
      }
      final converted = Conversions.inReporting(t, reporting);
      if (converted == null) {
        unconverted[t.currency] = (unconverted[t.currency] ?? 0) + 1;
        continue;
      }
      switch (t.type) {
        case TxnType.credit:
          credited += converted;
        case TxnType.refund:
          refunded += converted;
        case TxnType.debit:
          spent += converted;
        case TxnType.transfer:
          break;
      }
    }
    return MonthlyTotals(
      reporting: reporting,
      creditedMinor: credited,
      grossSpentMinor: spent,
      refundsMinor: refunded,
      perAccount: per,
      unconverted: unconverted,
      unconfirmed: unconfirmed,
    );
  }
}
