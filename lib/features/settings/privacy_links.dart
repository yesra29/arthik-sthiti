import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Where the public Privacy Policy lives. Change it here only.
const String kPrivacyPolicyUrl =
    'https://yesra29.github.io/arthik-sthiti/privacy-policy/';

/// Support and privacy enquiries.
const String kSupportEmail = 'fyesra0@gmail.com';

/// Opens a web page outside the app, in the user's browser. Arthik Sthiti itself has
/// no network permission, so the browser (not Arthik Sthiti) makes the request.
abstract interface class UrlOpener {
  /// True when something was launched; false when nothing could open [url].
  Future<bool> open(String url);
}

class SystemUrlOpener implements UrlOpener {
  const SystemUrlOpener();

  @override
  Future<bool> open(String url) async {
    try {
      return await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}

final urlOpenerProvider = Provider<UrlOpener>((ref) => const SystemUrlOpener());

/// Copies the support address to the clipboard.
Future<void> copySupportEmail() =>
    Clipboard.setData(const ClipboardData(text: kSupportEmail));
