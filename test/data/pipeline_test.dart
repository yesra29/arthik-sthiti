import 'package:arthiq/data/app_database.dart';
import 'package:arthiq/data/drift_repositories.dart';
import 'package:arthiq/data/ingestion_pipeline.dart';
import 'package:arthiq/data/queue_import.dart';
import 'package:arthiq/domain/domain.dart';
import 'package:arthiq/platform/queue_api.g.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../domain/helpers.dart'
    show gpay, gpayPaid250, hdfcDebit250, hdfcDebit500, sbiCredit500;
import '../support/fake_queue.dart';

const _debit250 = hdfcDebit250;
const _transferOut = hdfcDebit500;
const _transferIn = sbiCredit500;

void main() {
  late AppDatabase db;
  late FakeQueue queue;
  late DriftAccountRepository accounts;
  final base = DateTime(2025, 12, 12, 10).millisecondsSinceEpoch;

  void add(int id, String body, {int minutes = 0, String? sender}) =>
      queue.pending[id] = QueueItem(
        id: id,
        source: 'sms',
        sender: sender ?? 'AX-HDFCBK-S',
        body: body,
        receivedAt: base + minutes * 60000,
      );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    queue = FakeQueue();
    accounts = DriftAccountRepository(db);
    await accounts.add(
      const Account(
        id: 0,
        nickname: 'HDFC',
        bank: 'HDFC',
        last4: '1234',
        isDefaultUpi: true,
      ),
    );
    await accounts.add(
      const Account(id: 0, nickname: 'SBI', bank: 'SBI', last4: '5678'),
    );
  });
  tearDown(() => db.close());

  Future<List<Txn>> allTxns() =>
      DriftTxnRepository(db).between(DateTime(2000), DateTime(2100));

  test('queue row becomes a final categorised Txn and is acked', () async {
    add(1, _debit250);
    final r = await runIngestion(db, queue);
    expect(r.imported.acked, 1);
    expect(queue.pending, isEmpty);
    final t = (await allTxns()).single;
    expect((t.accountId, t.type, t.amountMinor), (1, TxnType.debit, 25000));
    expect(t.category, Category.food);
    expect(t.source, TxnSource.sms);
    expect((await DriftRawEventRepository(db).unprocessed()), isEmpty);
  });

  test('backfill re-reading a live-captured SMS adds no duplicate', () async {
    const body = 'Rs.99.00 debited from a/c XX1234 on 12-12-25 at CHAI POINT';
    final at = DateTime.now()
        .subtract(const Duration(days: 3))
        .millisecondsSinceEpoch;
    QueueItem item(int id, int offsetMs) => QueueItem(
      id: id,
      source: 'sms',
      sender: 'AX-HDFCBK-S',
      body: body,
      receivedAt: at + offsetMs,
    );
    queue.pending[1] = item(1, 0);
    await runIngestion(db, queue);
    queue.pending[2] = item(2, 40000); // the same message, read as history
    await runIngestion(db, queue);
    expect(await allTxns(), hasLength(1));
  });

  group('notification capture', () {
    // Same app, same text, same minute: indistinguishable by content.
    const pkg = gpay;
    const body = gpayPaid250;
    QueueItem n(int id, int offsetMs) => QueueItem(
      id: id,
      source: 'notification',
      packageName: pkg,
      body: body,
      receivedAt: base + offsetMs,
    );

    test('two genuine payments with identical text stay two', () async {
      queue.pending[1] = n(1, 0);
      queue.pending[2] = n(2, 20000); // separate postings, 20 s apart
      await runIngestion(db, queue);
      final txns = await allTxns();
      expect(txns, hasLength(2));
      expect(txns.map((t) => t.source).toSet(), {TxnSource.notification});
    });

    test('the same queue row delivered again adds nothing', () async {
      queue.pending[1] = n(1, 0);
      await runIngestion(db, queue);
      queue.pending[1] = n(1, 0); // retry after a crash before the ack
      await runIngestion(db, queue);
      expect(await allTxns(), hasLength(1));
    });
  });

  test('message text is blanked after the retention period only', () async {
    final old = DateTime.now().subtract(const Duration(days: 120));
    final fresh = DateTime.now().subtract(const Duration(days: 5));
    queue.pending[1] = QueueItem(
      id: 1,
      source: 'sms',
      sender: 'AX-HDFCBK-S',
      body: _debit250,
      receivedAt: old.millisecondsSinceEpoch,
    );
    queue.pending[2] = QueueItem(
      id: 2,
      source: 'sms',
      sender: 'AX-HDFCBK-S',
      body: hdfcDebit500,
      receivedAt: fresh.millisecondsSinceEpoch,
    );
    await runIngestion(db, queue);
    final rows = await db.select(db.rawEvents).get();
    final byQueue = {for (final r in rows) r.queueId: r.body};
    expect(byQueue[1], isEmpty);
    expect(byQueue[2], isNotEmpty);
    expect(await allTxns(), hasLength(2));
  });

  test('running twice, or replaying the queue, never duplicates', () async {
    add(1, _debit250);
    await importQueue(db, queue, simulateCrashBeforeAck: true);
    await runIngestion(db, queue); // re-imports row 1 as a no-op
    await runIngestion(db, queue);
    expect(await allTxns(), hasLength(1));
    expect(await db.select(db.rawEvents).get(), hasLength(1));
  });

  test(
    'debit and credit between own accounts merge into one transfer',
    () async {
      add(1, _transferOut);
      add(2, _transferIn, minutes: 3, sender: 'VM-SBIINB-S');
      await runIngestion(db, queue);
      final t = (await allTxns()).single;
      expect(t.type, TxnType.transfer);
      expect((t.accountId, t.toAccountId), (1, 2));
    },
  );

  test('unmatched account goes to the Other bucket (id 0)', () async {
    add(
      1,
      'Rs.99.00 debited from a/c XX9999 on 12-12-25 to VPA x@fakebank (UPI Ref No 222222222222)',
    );
    await runIngestion(db, queue);
    expect((await allTxns()).single.accountId, kOtherAccountId);
  });

  test('non-transaction text is processed without creating a Txn', () async {
    add(1, 'Rs.5,000.00 is due on 20-12-25 a/c XX1234');
    await runIngestion(db, queue);
    expect(await allTxns(), isEmpty);
    expect(await DriftRawEventRepository(db).unprocessed(), isEmpty);
  });

  test('only one default UPI account at a time', () async {
    final all = await accounts.all();
    expect(all.first.isOther, isTrue);
    expect(all.where((a) => a.isDefaultUpi), hasLength(1));
    await accounts.setDefaultUpi(2);
    final after = await accounts.all();
    expect(after.singleWhere((a) => a.isDefaultUpi).id, 2);
    expect(() => accounts.setDefaultUpi(99), throwsStateError);
  });

  test('add() ignores the passed id and stores only last4', () async {
    final a = await accounts.add(
      Account.fromNumber(
        id: 42,
        nickname: 'X',
        accountNumber: '9876 5432 1098 7654',
      ),
    );
    expect(a.id, isNot(42));
    expect(a.last4, '7654');
  });
}
