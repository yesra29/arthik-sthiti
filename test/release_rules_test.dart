import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the release-only start-up crash (R8 removed WorkManager's Room
/// database constructor). The real proof is `tool/verify_release_startup.sh`
/// against a release build; this keeps the rule and its wiring from being
/// deleted unnoticed.
void main() {
  _probeExclusion();
  test('the WorkManager keep rule exists and is wired into release builds', () {
    final rules = File('android/app/proguard-rules.pro').readAsStringSync();
    expect(
      rules,
      contains('-keepclassmembers class androidx.work.impl.WorkDatabase_Impl'),
    );
    expect(rules, contains('<init>();'));
    // Narrow: no blanket keeps.
    expect(rules, isNot(contains('-keep class **')));
    expect(rules, isNot(contains('-dontoptimize')));
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('"proguard-rules.pro"'));
    expect(gradle, isNot(contains('isMinifyEnabled = false')));
  });
}

/// The email notification probe is a debug diagnostic. It must exist only in
/// the debug source set and debug manifest, never in main or release.
void _probeExclusion() {
  test('the email probe lives only in the debug source set', () {
    final main = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    final debug = File('android/app/src/debug/AndroidManifest.xml')
        .readAsStringSync();
    expect(main, isNot(contains('EmailProbe')));
    expect(debug, contains('.EmailProbeListener'));
    expect(
      Directory('android/app/src/main')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.kt'))
          .where((f) => f.readAsStringSync().contains('EmailProbe')),
      isEmpty,
    );
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, isNot(contains('EmailProbe')));
    expect(gradle, isNot(contains('srcDir')));
  });
}
