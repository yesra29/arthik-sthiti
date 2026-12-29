// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/currency.dart';
import '../../domain/exchange.dart';
import '../../domain/models.dart';
import '../../domain/refunds.dart';
import '../../state/providers.dart';
import '../../ui/category_style.dart';
import '../../ui/format.dart';
import '../../ui/theme.dart';
import 'txn_editor.dart';

/// "Transaction Detail": amount, facts, and separate Edit and Delete actions.
class TxnDetailPage extends ConsumerWidget {
  const TxnDetailPage({super.key, required this.txn, this.accountName});
  final Txn txn;
  final String? accountName;

  String get _source => switch (txn.source) {
    TxnSource.manual => 'Cash entry (manual)',
    TxnSource.sms => 'Bank SMS',
    TxnSource.notification => 'Payment notification',
    TxnSource.email => 'Bank email notification',
    TxnSource.statement => 'Bank statement',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = txn;
    final isTransfer = t.type == TxnType.transfer;
    final color = switch (t.type) {
      TxnType.credit => creditColor(context),
      TxnType.debit => debitColor(context),
      TxnType.transfer => mutedGreen,
      TxnType.refund => creditColor(context),
    };
    final cat = isTransfer ? Category.transfer : t.category;
    final rows = <(String, String)>[
      ('Account', accountName ?? 'Other account'),
      ('Date', formatDate(t.date)),
      ('Category', cat.name),
      (
        'Currency',
        t.currencyUnconfirmed
            ? 'Not confirmed'
            : currencyLabel(Currency.find(t.currency) ?? Currency.inr),
      ),
      if (t.fxAmountMinor != null && t.fxCurrency != null)
        (
          'Converted',
          '${formatMoney(t.fxAmountMinor!, t.fxCurrency!)} at '
              '${formatRateE8(t.fxRateE8!)} on ${formatDate(t.fxRateDate!)} '
              '(${t.fxRateSource ?? 'manual'} rate)',
        ),
      ('Source', _source),
      if (t.refNo != null && t.refNo!.isNotEmpty) ('Reference', t.refNo!),
      if (t.note != null && t.note!.isNotEmpty) ('Note', t.note!),
    ];
    return Scaffold(
      appBar: AppBar(title: Text('Transaction')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
              children: [
                Container(
                  padding: EdgeInsets.symmetric(vertical: 24.h),
                  decoration: BoxDecoration(
                    color: forest,
                    borderRadius: BorderRadius.circular(28.r),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 56.w,
                        height: 56.h,
                        decoration: BoxDecoration(
                          color: cream.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(18.r),
                        ),
                        child: Icon(categoryIcon(cat), color: cream),
                      ),
                      SizedBox(height: 12.h),
                      Text(
                        t.merchant ?? (isTransfer ? 'Transfer' : 'Unknown'),
                        style: TextStyle(
                          color: cream,
                          fontWeight: FontWeight.w700,
                          fontSize: 16.sp,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        formatMoney(
                          t.type == TxnType.debit
                              ? -t.amountMinor
                              : t.amountMinor,
                          t.currency,
                          sign: t.type.isIncoming,
                        ),
                        style: TextStyle(
                          color: cream,
                          fontWeight: FontWeight.w800,
                          fontSize: 36.sp,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Pill(
                        isTransfer
                            ? 'Transfer · not counted'
                            : switch (t.type) {
                                TxnType.credit => 'Credit',
                                TxnType.refund => 'Refund · not income',
                                _ => 'Debit',
                              },
                        bg: isTransfer
                            ? lineColor
                            : (t.type.isIncoming ? tealTint : redTint),
                        fg: isTransfer ? mutedGreen : color,
                      ),
                    ],
                  ),
                ),
                if (t.currencyUnconfirmed && t.id != null) ...[
                  SizedBox(height: 16.h),
                  _ConfirmCurrency(txn: t),
                ],
                if (t.id != null &&
                    (t.type == TxnType.credit ||
                        t.type == TxnType.refund ||
                        t.type == TxnType.debit)) ...[
                  SizedBox(height: 16.h),
                  _RefundSection(txn: t),
                ],
                SizedBox(height: 16.h),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (i, r) in rows.indexed) ...[
                        if (i > 0) Divider(),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 14.h,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 96.w,
                                child: Text(
                                  r.$1,
                                  style: TextStyle(color: mutedGreen),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  r.$2,
                                  textAlign: TextAlign.end,
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: Key('delete-txn'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: debitColor(context),
                      ),
                      icon: Icon(Icons.delete_outline),
                      label: Text('Delete'),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (c) => AlertDialog(
                            title: Text('Delete transaction?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(c, false),
                                child: Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(c, true),
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                        );
                        if (ok != true || t.id == null) return;
                        await ref.read(txnRepoProvider).delete(t.id!);
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      key: Key('edit-txn'),
                      icon: Icon(Icons.edit_outlined),
                      label: Text('Edit'),
                      onPressed: () async {
                        await showTxnEditor(context, ref, existing: t);
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks the user which currency an ambiguous symbol (such as `$`) meant.
/// Only currencies with two decimals are offered, because the amount was read
/// with two decimals.
class _ConfirmCurrency extends ConsumerStatefulWidget {
  const _ConfirmCurrency({required this.txn});
  final Txn txn;

  @override
  ConsumerState<_ConfirmCurrency> createState() => _ConfirmCurrencyState();
}

class _ConfirmCurrencyState extends ConsumerState<_ConfirmCurrency> {
  String? _choice;

  @override
  Widget build(BuildContext context) {
    final options = [
      for (final c in Currency.all)
        if (c.minorDigits == 2) c,
    ];
    return Card(
      key: Key('confirm-currency'),
      margin: EdgeInsets.zero,
      color: sunshine.withValues(alpha: 0.3),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Which currency is this?',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 4.h),
            Text(
              'The message used a symbol that several currencies share, so '
              'Arthik Sthiti did not guess. It is left out of totals until you confirm.',
              style: TextStyle(fontSize: 12.sp, color: mutedGreen),
            ),
            SizedBox(height: 8.h),
            DropdownButtonFormField<String>(
              key: Key('confirm-currency-pick'),
              isExpanded: true,
              initialValue: _choice,
              decoration: InputDecoration(labelText: 'Currency'),
              items: [
                for (final c in options)
                  DropdownMenuItem(
                    value: c.code,
                    child: Text(
                      currencyLabel(c),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _choice = v),
            ),
            SizedBox(height: 8.h),
            FilledButton(
              key: Key('confirm-currency-save'),
              onPressed: _choice == null
                  ? null
                  : () async {
                      final t = widget.txn;
                      await ref
                          .read(txnRepoProvider)
                          .update(t.copyWith(currency: _choice, clearFx: true));
                      await ref.read(conversionServiceProvider).apply();
                      if (context.mounted) Navigator.pop(context);
                    },
              child: Text('Confirm currency'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Refund controls on the detail page. Everything here is a manual action;
/// nothing is ever classified as a refund automatically.
class _RefundSection extends ConsumerStatefulWidget {
  const _RefundSection({required this.txn});
  final Txn txn;

  @override
  ConsumerState<_RefundSection> createState() => _RefundSectionState();
}

class _RefundSectionState extends ConsumerState<_RefundSection> {
  late final Future<List<Txn>> _all = _load();
  bool _busy = false;

  Future<List<Txn>> _load() {
    final t = widget.txn;
    // Expenses are looked for up to two years before a refund, and refunds
    // up to ten years after an expense.
    final from = t.type == TxnType.debit
        ? t.date
        : DateTime(t.date.year - 2, t.date.month, t.date.day);
    final to = t.type == TxnType.debit
        ? DateTime(t.date.year + 10, t.date.month, t.date.day)
        : t.date.add(const Duration(days: 2));
    return ref.read(txnRepoProvider).between(from, to);
  }

  Future<void> _markRefund() async {
    final t = widget.txn;
    final all = await _all;
    if (!mounted) return;
    final candidates = RefundRules.candidateExpenses(t, all);
    final picked = await showDialog<_Pick>(
      context: context,
      builder: (c) => _PickOriginal(refund: t, candidates: candidates),
    );
    if (picked == null) return;
    setState(() => _busy = true);
    await ref
        .read(txnRepoProvider)
        .update(t.copyWith(type: TxnType.refund, refundedTxnId: picked.id));
    await ref.read(conversionServiceProvider).apply();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _unmark() async {
    final t = widget.txn;
    setState(() => _busy = true);
    await ref
        .read(txnRepoProvider)
        .update(t.copyWith(type: TxnType.credit, clearRefundLink: true));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _relink() async {
    final t = widget.txn;
    final all = await _all;
    if (!mounted) return;
    final picked = await showDialog<_Pick>(
      context: context,
      builder: (c) => _PickOriginal(
        refund: t,
        candidates: RefundRules.candidateExpenses(t, all),
        selected: t.refundedTxnId,
      ),
    );
    if (picked == null) return;
    await ref
        .read(txnRepoProvider)
        .update(
          picked.id == null
              ? t.copyWith(clearRefundLink: true)
              : t.copyWith(refundedTxnId: picked.id),
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.txn;
    final reporting = ref.watch(reportingCurrencyProvider);
    return FutureBuilder<List<Txn>>(
      future: _all,
      builder: (context, snap) {
        final all = snap.data ?? const <Txn>[];
        final children = <Widget>[];
        if (t.type == TxnType.credit) {
          children.addAll([
            Text(
              'Is this money back for something you bought?',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 4.h),
            Text(
              'Marking it as a refund takes it out of income and subtracts it '
              'from spending. Arthik Sthiti never does this by itself.',
              style: TextStyle(fontSize: 12.sp, color: mutedGreen),
            ),
            SizedBox(height: 8.h),
            OutlinedButton(
              key: Key('mark-refund'),
              onPressed: _busy || !RefundRules.canMarkAsRefund(t)
                  ? null
                  : _markRefund,
              child: Text('Mark as refund'),
            ),
          ]);
        } else if (t.type == TxnType.refund) {
          final orig = RefundRules.originalOf(t, all);
          children.add(
            Text('Refund', style: TextStyle(fontWeight: FontWeight.w800)),
          );
          children.add(SizedBox(height: 4.h));
          if (orig == null) {
            children.add(
              Text(
                key: Key('refund-unmatched'),
                t.refundedTxnId == null
                    ? 'Unmatched: not linked to an expense. It still reduces '
                          'spending in the month it was received.'
                    : 'The linked expense could not be found.',
                style: TextStyle(fontSize: 12.sp, color: mutedGreen),
              ),
            );
          } else {
            final siblings = RefundRules.refundsOf(orig, all);
            children.add(
              ListTile(
                key: Key('refund-original'),
                contentPadding: EdgeInsets.zero,
                title: Text(orig.merchant ?? 'Expense'),
                subtitle: Text(
                  '${formatDate(orig.date)} · '
                  '${formatMoney(orig.amountMinor, orig.currency)}',
                ),
                trailing: Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => TxnDetailPage(txn: orig),
                  ),
                ),
              ),
            );
            children.addAll(_notes(orig, siblings, reporting));
          }
          children.add(SizedBox(height: 8.h));
          children.add(
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: Key('relink-refund'),
                    onPressed: _busy ? null : _relink,
                    child: Text(orig == null ? 'Link to expense' : 'Change'),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: OutlinedButton(
                    key: Key('unmark-refund'),
                    onPressed: _busy ? null : _unmark,
                    child: Text('Not a refund'),
                  ),
                ),
              ],
            ),
          );
        } else {
          final refunds = RefundRules.refundsOf(t, all);
          if (refunds.isEmpty) return SizedBox.shrink();
          children.add(
            Text(
              'Refunds on this expense',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          );
          for (final r in refunds) {
            children.add(
              ListTile(
                key: Key('expense-refund-${r.id}'),
                contentPadding: EdgeInsets.zero,
                title: Text(formatMoney(r.amountMinor, r.currency)),
                subtitle: Text(formatDate(r.date)),
                trailing: Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => TxnDetailPage(txn: r),
                  ),
                ),
              ),
            );
          }
          children.addAll(_notes(t, refunds, reporting));
        }
        return Card(
          key: Key('refund-section'),
          margin: EdgeInsets.zero,
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        );
      },
    );
  }

  List<Widget> _notes(Txn expense, List<Txn> refunds, String reporting) {
    final out = <Widget>[];
    if (RefundRules.isCrossCurrency(expense, refunds)) {
      out.add(
        Text(
          key: Key('refund-cross-currency'),
          'Some refunds are in a different currency from the expense. Each '
          'keeps its own amount and stored conversion, so totals can differ '
          'slightly from the original price.',
          style: TextStyle(fontSize: 12.sp, color: mutedGreen),
        ),
      );
    }
    final over = RefundRules.exceeds(expense, refunds, reporting);
    if (over == true) {
      out.add(
        Padding(
          padding: EdgeInsets.only(top: 6.h),
          child: Text(
            key: Key('refund-exceeds'),
            'Refunds linked to this expense add up to more than its amount. '
            'Nothing was changed; check the links if that is not expected.',
            style: TextStyle(
              fontSize: 12.sp,
              color: debitColor(context),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    } else if (over == null) {
      out.add(
        Padding(
          padding: EdgeInsets.only(top: 6.h),
          child: Text(
            'Arthik Sthiti cannot compare these amounts because a conversion is '
            'missing.',
            style: TextStyle(fontSize: 12.sp, color: mutedGreen),
          ),
        ),
      );
    }
    return out;
  }
}

class _Pick {
  const _Pick(this.id);
  final int? id;
}

/// Lets the user choose the expense a refund belongs to, or none.
class _PickOriginal extends StatelessWidget {
  const _PickOriginal({
    required this.refund,
    required this.candidates,
    this.selected,
  });
  final Txn refund;
  final List<Txn> candidates;
  final int? selected;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Which purchase was refunded?'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              key: Key('pick-none'),
              title: Text('Not sure / leave unmatched'),
              onTap: () => Navigator.pop(context, _Pick(null)),
            ),
            for (final c in candidates.take(60))
              ListTile(
                key: Key('pick-${c.id}'),
                selected: c.id == selected,
                title: Text(c.merchant ?? c.category.name),
                subtitle: Text(
                  '${formatDate(c.date)}'
                  '${c.currency != refund.currency ? ' · ${c.currency}' : ''}',
                ),
                trailing: Text(formatMoney(c.amountMinor, c.currency)),
                onTap: () => Navigator.pop(context, _Pick(c.id)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
      ],
    );
  }
}
