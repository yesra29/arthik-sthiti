import 'package:arthiq/data/app_database.dart';
import 'package:drift/drift.dart' show OrderingTerm;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a v1 database upgrades and existing INR rows are unchanged', () async {
    const v1 = '''
      CREATE TABLE accounts (id INTEGER PRIMARY KEY AUTOINCREMENT, nickname TEXT NOT NULL,
        bank TEXT, last4 TEXT NOT NULL CHECK (length(last4) <= 4),
        is_default_upi INTEGER NOT NULL DEFAULT 0);
      CREATE TABLE txns (id INTEGER PRIMARY KEY AUTOINCREMENT, account_id INTEGER NOT NULL,
        to_account_id INTEGER, type TEXT NOT NULL,
        amount_paise INTEGER NOT NULL CHECK (amount_paise > 0), date INTEGER NOT NULL,
        category TEXT NOT NULL, merchant TEXT, note TEXT, ref_no TEXT,
        edited_by_user INTEGER NOT NULL DEFAULT 0, source TEXT NOT NULL,
        verified INTEGER NOT NULL DEFAULT 0, excluded_by_statement INTEGER NOT NULL DEFAULT 0,
        raw_event_id INTEGER UNIQUE);
      INSERT INTO accounts (nickname, last4) VALUES ('HDFC', '1234');
      INSERT INTO txns (account_id, type, amount_paise, date, category, source, merchant)
        VALUES (1, 'debit', 125050, 1700000000000, 'food', 'sms', 'Cafe');
      PRAGMA user_version = 1;
    ''';
    final db = AppDatabase(
      NativeDatabase.memory(setup: (raw) => raw.execute(v1)),
    );
    final t = await db.select(db.txns).getSingle();
    expect(t.amountMinor, 125050);
    expect(t.currency, 'INR');
    expect(t.merchant, 'Cafe');
    expect(t.fxAmountMinor, isNull);
    final a = await db.select(db.accounts).getSingle();
    expect(a.currency, 'INR');
    expect(await db.select(db.exchangeRates).get(), isEmpty);
    expect(await db.select(db.importedRows).get(), isEmpty);
    await db.close();
  });

  test(
    'a v2 database gains refunded_txn_id and its rows are unchanged',
    () async {
      const v2 = '''
      CREATE TABLE accounts (id INTEGER PRIMARY KEY AUTOINCREMENT, nickname TEXT NOT NULL,
        bank TEXT, last4 TEXT NOT NULL CHECK (length(last4) <= 4),
        is_default_upi INTEGER NOT NULL DEFAULT 0, currency TEXT NOT NULL DEFAULT 'INR');
      CREATE TABLE txns (id INTEGER PRIMARY KEY AUTOINCREMENT, account_id INTEGER NOT NULL,
        to_account_id INTEGER, type TEXT NOT NULL,
        amount_paise INTEGER NOT NULL CHECK (amount_paise > 0), date INTEGER NOT NULL,
        category TEXT NOT NULL, merchant TEXT, note TEXT, ref_no TEXT,
        edited_by_user INTEGER NOT NULL DEFAULT 0, source TEXT NOT NULL,
        verified INTEGER NOT NULL DEFAULT 0, excluded_by_statement INTEGER NOT NULL DEFAULT 0,
        raw_event_id INTEGER UNIQUE, currency TEXT NOT NULL DEFAULT 'INR',
        fx_amount_minor INTEGER, fx_currency TEXT, fx_rate_e8 INTEGER,
        fx_rate_date INTEGER, fx_rate_source TEXT);
      INSERT INTO accounts (nickname, last4) VALUES ('HDFC', '1234');
      INSERT INTO txns (account_id, type, amount_paise, date, category, source, merchant)
        VALUES (1, 'credit', 500000, 1700000000000, 'salary', 'sms', 'Employer'),
               (1, 'debit', 125050, 1700000100000, 'food', 'sms', 'Cafe');
      PRAGMA user_version = 2;
    ''';
      final db = AppDatabase(
        NativeDatabase.memory(setup: (raw) => raw.execute(v2)),
      );
      final rows = await (db.select(
        db.txns,
      )..orderBy([(t) => OrderingTerm.asc(t.id)])).get();
      expect(rows.map((r) => r.type), ['credit', 'debit']);
      expect(rows.map((r) => r.amountMinor), [500000, 125050]);
      expect(rows.map((r) => r.merchant), ['Employer', 'Cafe']);
      expect(rows.every((r) => r.refundedTxnId == null), isTrue);
      await db.close();
    },
  );
}
