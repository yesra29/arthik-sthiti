# Third-party SDK and dependency audit

Checked against `pubspec.yaml`, `pubspec.lock`, `android/app/build.gradle.kts`
and the pub cache sources. **No analytics, advertising, attribution,
crash-reporting, cloud, login or payment SDK is present.**

## Direct dependencies

| Package | Purpose | Network behaviour |
|---|---|---|
| `drift`, `drift_flutter` (with `sqlite3`, `sqlite3_flutter_libs`) | Local SQLite database | None |
| `flutter_riverpod` | State management | None |
| `fl_chart` | Charts | None |
| `flutter_screenutil`, `material_ui`, `intl` | UI sizing, widgets, formatting | None |
| `local_auth` | Optional App lock (system biometric/screen-lock prompt) | None |
| `pdfrx` (with `pdfrx_engine`, `pdfium_flutter`, `pdfium_dart`) | Read the text layer of statement PDFs | Library contains code to fetch remote PDFs and PDFium binaries at build time; Arthik Sthiti calls only `PdfDocument.openData` on in-memory bytes. No `INTERNET` permission in release |
| `url_launcher` (promoted from transitive in this change) | Open the privacy-policy page in the browser | The browser makes the request, not Arthik Sthiti. Only `launchUrl` with the policy URL |
| `pigeon` (dev only) | Generates the Kotlin/Dart bridge | Build-time only |

## Android (Kotlin) dependencies

`androidx.work:work-runtime:2.10.0`, `kotlinx-coroutines-android`,
`androidx.core:core-ktx`, `androidx.appcompat`. WorkManager contributes
`WAKE_LOCK`, `FOREGROUND_SERVICE`, `RECEIVE_BOOT_COMPLETED`,
`ACCESS_NETWORK_STATE`.

## Transitive packages with network-capable code

`http`, `web`, and the pdfrx remote-file cache exist in the dependency graph.
Arthik Sthiti has no code path that calls them with user data, and the release
manifest has no `INTERNET` permission, so connections cannot be opened.

## Open points

- Pub packages were not individually source-audited beyond `pdfrx`,
  `pdfrx_engine`, `pdfium_flutter`, `pdfium_dart` and manifest merging.
  **NEEDS VERIFICATION:** run a final check of the exact release AAB
  (`aapt dump permissions`, `tool/verify_release_manifest.py` when finished).
- Google Play's Data safety form expects SDK data practices to be declared.
  With no SDK sending data, there is nothing to declare for SDKs, but this rests on
  the permission check above.
