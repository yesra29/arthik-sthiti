import 'dart:io';

import 'package:arthiq/statement/layout.dart';
import 'package:arthiq/statement/models.dart';
import 'package:arthiq/statement/parser.dart';
import 'package:flutter_test/flutter_test.dart';

ParsedStatement parseFixture(String name) {
  final text = File('test/statement/fixtures/$name.txt').readAsStringSync();
  return const StatementParser().parse(pagesFromMonospace(text));
}

void main() {
  wrappedHeaderTests();
  // The five layouts below are SYNTHETIC: modelled on each bank's usual
  // column order, not copied from real statements.
  const banks = {
    'hdfc': ('HDFC Bank', 'INR'),
    'icici': ('ICICI Bank', 'INR'),
    'sbi': ('State Bank of India', 'INR'),
    'axis': ('Axis Bank', 'INR'),
    'kotak': ('Kotak Mahindra Bank', null),
  };

  for (final e in banks.entries) {
    group('${e.key} synthetic layout', () {
      late ParsedStatement s;
      setUp(() => s = parseFixture(e.key));

      test('recognises the bank, account tail and currency', () {
        expect(s.bankId, e.key);
        expect(s.bankName, e.value.$1);
        expect(s.last4, '1234');
        expect(s.currency, e.value.$2);
      });

      test('reads every row across both pages', () {
        expect(s.rows.length, 10);
        expect(s.skippedLines, 0);
        expect(s.debitsMinor, 3130975);
        expect(s.creditsMinor, 8631140);
        expect(s.rows.first.date, DateTime(2025, 12, 1));
        expect(s.rows.first.isDebit, isTrue);
        expect(s.rows.first.amountMinor, 125000);
        expect(s.rows[1].isDebit, isFalse);
        expect(s.rows.last.amountMinor, 99900);
        expect(s.rows.last.isDebit, isFalse);
      });

      test('joins wrapped description lines', () {
        expect(s.rows[1].description, contains('SALARY PAYMENT'));
        expect(s.rows[0].description, isNot(contains('SALARY')));
      });

      test('balances reconcile with no mismatched rows', () {
        expect(s.openingMinor, 5000000);
        expect(s.closingMinor, 10500165);
        expect(s.differenceMinor, 0);
        expect(s.reconciles, isTrue);
        expect(s.mismatchedRows, 0);
      });

      test('keeps the printed reference', () {
        expect(s.rows.first.ref, contains('534012345671'));
      });
    });
  }

  test('a missing row shows up as a reconciliation difference', () {
    var text = File('test/statement/fixtures/hdfc.txt').readAsStringSync();
    final lines = text.split('\n')..removeWhere((l) => l.contains('ATM WDL'));
    final s = const StatementParser().parse(
      pagesFromMonospace(lines.join('\n')),
    );
    expect(s.rows.length, 9);
    expect(s.reconciles, isFalse);
    expect(s.mismatchedRows, greaterThan(0));
    expect(s.differenceMinor, 500000);
  });

  test('scanned or empty PDFs are reported as unsupported', () {
    expect(
      () => const StatementParser().parse(const [PageText([])]),
      throwsA(
        isA<StatementException>().having(
          (e) => e.problem,
          'problem',
          StatementProblem.scanned,
        ),
      ),
    );
  });

  test('an unrecognised bank is not guessed at', () {
    final text = File('test/statement/fixtures/hdfc.txt')
        .readAsStringSync()
        .replaceAll('HDFC BANK LIMITED', 'SOME OTHER BANK');
    // The fixture narrations mention HDFC0000001; remove that too.
    final cleaned = text.replaceAll('HDFC', 'XXXX');
    expect(
      () => const StatementParser().parse(pagesFromMonospace(cleaned)),
      throwsA(
        isA<StatementException>().having(
          (e) => e.problem,
          'problem',
          StatementProblem.unsupportedBank,
        ),
      ),
    );
  });

  test('statement dates', () {
    expect(parseStatementDate('05/12/25'), DateTime(2025, 12, 5));
    expect(parseStatementDate('05-Dec-2025'), DateTime(2025, 12, 5));
    expect(parseStatementDate('05 Dec 2025'), DateTime(2025, 12, 5));
    expect(parseStatementDate('31/02/2025'), isNull);
    expect(parseStatementDate('hello'), isNull);
  });
}

/// Headings that wrap onto several lines and other column arrangements.
/// All fixtures are SYNTHETIC; none proves compatibility with a real bank.
void wrappedHeaderTests() {
  group('wrapped and rearranged headings (synthetic)', () {
    final plain = parseFixture('hdfc');

    for (final name in [
      'hdfc_wrapped2',
      'hdfc_wrapped3',
      'hdfc_credit_first',
    ]) {
      test('$name reads the same transactions as the single-line heading', () {
        final s = parseFixture(name);
        expect(s.rows.length, plain.rows.length);
        expect(s.skippedLines, 0);
        expect(s.warnings, isEmpty);
        expect(s.debitsMinor, plain.debitsMinor);
        expect(s.creditsMinor, plain.creditsMinor);
        expect(s.closingMinor, plain.closingMinor);
        expect(s.rows.where((r) => r.balanceMismatch), isEmpty);
        for (var i = 0; i < s.rows.length; i++) {
          expect(s.rows[i].date, plain.rows[i].date);
          expect(s.rows[i].isDebit, plain.rows[i].isDebit);
          expect(s.rows[i].amountMinor, plain.rows[i].amountMinor);
          expect(s.rows[i].ref, plain.rows[i].ref);
          expect(s.rows[i].description, plain.rows[i].description);
        }
      });
    }

    test('a heading label under no column is flagged, not guessed', () {
      expect(
        () => parseFixture('hdfc_ambiguous'),
        throwsA(
          isA<StatementException>().having(
            (e) => e.problem,
            'problem',
            StatementProblem.unclearLayout,
          ),
        ),
      );
    });

    test('two columns with the same meaning are flagged, not guessed', () {
      expect(
        () => parseFixture('hdfc_duplicate_money'),
        throwsA(
          isA<StatementException>().having(
            (e) => e.problem,
            'problem',
            StatementProblem.unclearLayout,
          ),
        ),
      );
    });

    test('an unclear page is skipped with a warning; clear pages import', () {
      String read(String n) =>
          File('test/statement/fixtures/$n.txt').readAsStringSync();
      final page1 = read('hdfc').split('\f').first;
      final page2 = read('hdfc_ambiguous').split('\f').last;
      final s = const StatementParser().parse(
        pagesFromMonospace('$page1\f$page2'),
      );
      expect(s.rows, isNotEmpty);
      expect(s.rows.length, lessThan(plain.rows.length));
      expect(s.warnings.single, contains('Page 2'));
    });

    test('an unclear heading never turns data rows into transactions', () {
      final text = File('test/statement/fixtures/hdfc_ambiguous.txt')
          .readAsStringSync();
      try {
        final s = const StatementParser().parse(pagesFromMonospace(text));
        expect(s.rows, isEmpty);
      } on StatementException {
        // expected
      }
    });
  });
}
