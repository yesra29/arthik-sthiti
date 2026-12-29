import 'dart:io';

import 'package:arthiq/features/settings/privacy_links.dart';
import 'package:flutter_test/flutter_test.dart';

/// Keeps the public policy page, the policy source, the in-app link and the
/// Pages workflow consistent with one another.
void main() {
  final html = File('docs/privacy-website/index.html').readAsStringSync();
  final md = File('docs/play-store/PRIVACY_POLICY.md').readAsStringSync();
  final flow = File('.github/workflows/privacy-pages.yml').readAsStringSync();

  test('policy page carries the contact, effective date and canonical URL', () {
    expect(html, contains('mailto:$kSupportEmail'));
    expect(html, contains('<link rel="canonical" href="$kPrivacyPolicyUrl">'));
    expect(html, contains('<html lang="en">'));
    expect(html, contains('name="viewport"'));
    expect(html, contains('Effective date:</strong> 28 December 2026'));
    expect(md, contains('**Effective date:** 28 December 2026'));
    expect(md, contains(kSupportEmail));
  });

  test('every policy section appears on the page, in order', () {
    final headings = RegExp(
      r'^## (\d+)\. (.+)$',
      multiLine: true,
    ).allMatches(md).toList();
    expect(headings.length, 20);
    var from = 0;
    for (final m in headings) {
      final at = html.indexOf(
        '${m[1]}. ${m[2]!.replaceAll("'", '&#x27;')}</h2>',
        from,
      );
      expect(at, greaterThan(-1), reason: 'section ${m[1]} missing or moved');
      from = at;
    }
  });

  test('the page has no scripts, trackers or third-party resources', () {
    expect(html, isNot(contains('<script')));
    expect(html, isNot(contains('<iframe')));
    final refs = RegExp(r'''(?:src|href)="(https?:[^"]+)"''')
        .allMatches(html)
        .map((m) => m[1]!)
        .toSet();
    for (final u in refs) {
      expect(
        u.startsWith('https://yesra29.github.io/arthik-sthiti/'),
        isTrue,
        reason: 'external reference $u',
      );
    }
    final css = File('docs/privacy-website/styles.css').readAsStringSync();
    expect(css, isNot(contains('http')));
    expect(css, isNot(contains('@import')));
  });

  test('the public policy carries no publisher-status wording', () {
    for (final text in [html, md]) {
      expect(text.toLowerCase(), isNot(contains('individual developer')));
      expect(text.toLowerCase(), isNot(contains('publisher')));
    }
  });

  test('the public policy avoids implementation jargon', () {
    for (final term in [
      'sqlite',
      'workmanager',
      'pdfium',
      'pdfrx',
      'drift',
      'pigeon',
      'capture queue',
      'duplicate-detection',
    ]) {
      expect(md.toLowerCase(), isNot(contains(term)), reason: term);
      expect(html.toLowerCase(), isNot(contains(term)), reason: term);
    }
  });

  test('the policy states the facts the audit found', () {
    for (final fact in [
      'does not encrypt this database itself',
      '100 days',
      'phone-to-phone transfer',
      'no single "delete all my data" button',
      'READ_SMS',
      'last three months',
      'does not request Android\'s internet permission',
      '92 days',
      'deleting a transaction does not delete that saved text',
    ]) {
      expect(md.replaceAll(RegExp(r'\s+'), ' '), contains(fact));
    }
  });

  test('the Pages workflow publishes only the privacy site', () {
    expect(
      flow,
      contains('cp -r docs/privacy-website/. _site/privacy-policy/'),
    );
    expect(flow, isNot(contains('path: docs')));
    expect(flow, contains('path: _site'));
    expect(
      kPrivacyPolicyUrl,
      'https://yesra29.github.io/arthik-sthiti/privacy-policy/',
    );
  });
}
