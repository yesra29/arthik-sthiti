import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the privacy promises that live in the Android manifest.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();

  test('release manifest never asks for network access', () {
    expect(manifest, isNot(contains('android.permission.INTERNET')));
  });

  test('cloud backup of app data is excluded', () {
    expect(manifest, contains('android:dataExtractionRules='));
    expect(manifest, contains('android:fullBackupContent='));
    final rules = File('android/app/src/main/res/xml/data_extraction_rules.xml')
        .readAsStringSync();
    final cloud = RegExp(r'<cloud-backup>([\s\S]*?)</cloud-backup>')
        .firstMatch(rules)!
        .group(1)!;
    expect(cloud, contains('<exclude domain="database"'));
    expect(cloud, isNot(contains('<include')));
    final legacy = File('android/app/src/main/res/xml/backup_rules.xml')
        .readAsStringSync();
    expect(legacy, contains('<exclude domain="database"'));
    expect(legacy, isNot(contains('<include')));
  });

  test('SMS permissions are declared in the shared manifest only', () {
    expect(manifest, contains('android.permission.RECEIVE_SMS'));
    expect(manifest, contains('android.permission.READ_SMS'));
    final full = Directory('android/app/src/full');
    // The `full` flavour adds no code or resources of its own.
    expect(
      !full.existsSync() ||
          full.listSync(recursive: true).whereType<File>().isEmpty,
      isTrue,
    );
  });
}
