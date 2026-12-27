/// A parsed DLT SMS header such as `AX-HDFCBK-S`.
class SenderHeader {
  const SenderHeader(this.region, this.header, this.suffix);
  final String region;
  final String header;
  final String suffix;

  static final RegExp _pattern = RegExp(
    r'^([A-Z0-9]{2})-([A-Z0-9]{3,9})-([A-Z])$',
  );

  /// Returns null for anything that is not a DLT header (for example personal
  /// phone numbers).
  static SenderHeader? tryParse(String raw) {
    final m = _pattern.firstMatch(raw.trim().toUpperCase());
    if (m == null) return null;
    return SenderHeader(m.group(1)!, m.group(2)!, m.group(3)!);
  }

  /// Only service (`S`) and transactional (`T`) headers are acceptable.
  bool get isTransactional => suffix == 'S' || suffix == 'T';
}

/// User-editable allowlist of bank/UPI sender HEADERs (without region/suffix).
class BankSenderAllowlist {
  BankSenderAllowlist(Iterable<String> headers)
    : headers = Set.unmodifiable(headers.map((h) => h.trim().toUpperCase()));

  /// Seeded with major banks and UPI apps.
  ///
  /// UNVERIFIED: header names are best-effort and must be checked against real
  /// messages on a device.
  factory BankSenderAllowlist.seeded() => BankSenderAllowlist([
    'HDFCBK', 'HDFCBN', //
    'SBIINB', 'SBIUPI', 'SBICRD', 'SBIPSG', //
    'ICICIB', 'ICICIT', //
    'AXISBK', //
    'KOTAKB', //
    'PNBSMS', 'BOIIND', 'CANBNK', 'UNIONB', 'IDFCFB', 'INDBNK', 'YESBNK',
    'PAYTMB', //
  ]);

  final Set<String> headers;

  bool contains(String header) => headers.contains(header.trim().toUpperCase());
  BankSenderAllowlist withAdded(String header) =>
      BankSenderAllowlist({...headers, header});
  BankSenderAllowlist withRemoved(String header) => BankSenderAllowlist(
    headers.where((h) => h != header.trim().toUpperCase()),
  );
}

/// Maps SMS headers to canonical bank keys (used for account tie-breaks).
class BankDirectory {
  BankDirectory(Map<String, String> headerToBank)
    : _map = {
        for (final e in headerToBank.entries) e.key.toUpperCase(): e.value,
      };

  /// UNVERIFIED seed, like [BankSenderAllowlist.seeded].
  factory BankDirectory.defaults() => BankDirectory({
    'HDFCBK': 'HDFC',
    'HDFCBN': 'HDFC',
    'SBIINB': 'SBI',
    'SBIUPI': 'SBI',
    'SBICRD': 'SBI',
    'SBIPSG': 'SBI',
    'ICICIB': 'ICICI',
    'ICICIT': 'ICICI',
    'AXISBK': 'AXIS',
    'KOTAKB': 'KOTAK',
    'PNBSMS': 'PNB',
    'BOIIND': 'BOI',
    'CANBNK': 'CANARA',
    'UNIONB': 'UNION',
    'IDFCFB': 'IDFC',
    'INDBNK': 'INDIAN',
    'YESBNK': 'YES',
  });

  final Map<String, String> _map;

  /// [sender] is a full header like `AX-HDFCBK-S`; returns null when unknown.
  String? bankForSender(String? sender) {
    if (sender == null) return null;
    final h = SenderHeader.tryParse(sender);
    return h == null ? null : _map[h.header];
  }
}

/// Messaging apps are deliberately not a kind: bank SMS is captured directly
/// from the SMS broadcast and history, never from messaging-app notifications.
///
/// `email` apps are only containers for bank transaction emails. A notification
/// from one is read only when its sender address is on the
/// [EmailSenderAllowlist]; see [CaptureGates.checkEmailNotification].
enum NotificationAppKind { payment, bank, email }

/// Personal messaging apps. They are NEVER a notification source, whatever the
/// user types or an old stored setting says: bank SMS comes only from the
/// native SMS receiver. This list is a hard block, checked in the gates and
/// when the allowlist is edited or loaded. It is not exhaustive (any app can
/// be a messenger), which is why nothing is ever read from a package that is
/// not explicitly on the allowlist.
class MessagingApps {
  MessagingApps._();

  static const Set<String> blocked = {
    // SMS / RCS
    'com.google.android.apps.messaging', // Google Messages
    'com.samsung.android.messaging', // Samsung Messages
    'com.android.mms',
    'com.android.messaging',
    'com.oneplus.mms',
    'com.miui.mms',
    'com.coloros.mms',
    'com.truecaller',
    // Chat
    'com.whatsapp',
    'com.whatsapp.w4b',
    'org.telegram.messenger',
    'org.telegram.messenger.web',
    'org.thunderdog.challegram',
    'org.thoughtcrime.securesms', // Signal
    'com.facebook.orca', // Messenger
    'com.instagram.android',
    'com.snapchat.android',
    'com.discord',
    'jp.naver.line.android',
    'com.viber.voip',
    'com.skype.raider',
    'com.microsoft.teams',
    'com.slack',
    'im.vector.app',
    'com.imo.android.imoim',
  };

  static bool isBlocked(String packageName) =>
      blocked.contains(packageName.trim().toLowerCase()) ||
      blocked.contains(packageName.trim());
}

/// A syntactically strict, lower-cased email address. ASCII only on purpose:
/// look-alike (homograph) domains must not match an allowlisted one.
class EmailAddress {
  const EmailAddress._(this.value);
  final String value;

  String get domain => value.substring(value.indexOf('@') + 1);

  static final RegExp _addr = RegExp(
    r'^[a-z0-9][a-z0-9._%+\-]{0,63}@[a-z0-9](?:[a-z0-9\-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9\-]{0,61}[a-z0-9])?)+$',
  );
  static final RegExp _domain = RegExp(
    r'^[a-z0-9](?:[a-z0-9\-]{0,61}[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9\-]{0,61}[a-z0-9])?)+$',
  );

  static EmailAddress? tryParse(String raw) {
    final v = raw.trim().toLowerCase();
    return _addr.hasMatch(v) ? EmailAddress._(v) : null;
  }

  /// The one address a notification identifies as its sender, taken ONLY from
  /// `mailto:` person URIs (structured data). Display names, titles and body
  /// text are never consulted. Returns null when there is no address, more
  /// than one distinct address, or any URI that is not a clean `mailto:`.
  static EmailAddress? singleFromMailtoUris(Iterable<String> uris) {
    EmailAddress? found;
    for (final raw in uris) {
      final u = raw.trim();
      if (u.length < 8 || u.substring(0, 7).toLowerCase() != 'mailto:') {
        continue; // contact lookup URIs etc. carry no address
      }
      var rest = u.substring(7);
      final q = rest.indexOf('?');
      if (q >= 0) rest = rest.substring(0, q);
      final a = tryParse(rest);
      if (a == null) return null; // malformed or odd: refuse, do not guess
      if (found != null && found.value != a.value) return null; // ambiguous
      found = a;
    }
    return found;
  }

  static bool isValidDomain(String raw) =>
      _domain.hasMatch(raw.trim().toLowerCase());
}

/// Allowlist of verified bank sender addresses and domains for email
/// notifications. An entry with `@` is one exact address; an entry without is
/// one exact domain (sub-domains do NOT match). Empty means nothing matches.
class EmailSenderAllowlist {
  EmailSenderAllowlist(Iterable<String> entries)
    : entries = Set.unmodifiable({for (final e in entries) ?_normalise(e)});

  /// UNVERIFIED seed (bank domains from public sources, not yet checked
  /// against real alert emails on a device). Email capture is off until the
  /// user enables an email app, and anything not matching is dropped.
  factory EmailSenderAllowlist.seeded() => EmailSenderAllowlist(const [
    'hdfcbank.net',
    'icicibank.com',
    'axisbank.com',
    'alerts.sbi.co.in',
    'kotak.com',
  ]);

  final Set<String> entries;

  static String? _normalise(String raw) {
    final v = raw.trim().toLowerCase();
    if (v.contains('@')) return EmailAddress.tryParse(v)?.value;
    return EmailAddress.isValidDomain(v) ? v : null;
  }

  /// Whether [entry] is a valid address or domain to add.
  static bool isValidEntry(String raw) => _normalise(raw) != null;

  bool contains(EmailAddress a) =>
      entries.contains(a.value) || entries.contains(a.domain);

  EmailSenderAllowlist withAdded(String entry) =>
      EmailSenderAllowlist({...entries, entry});
  EmailSenderAllowlist withRemoved(String entry) => EmailSenderAllowlist(
    entries.where((e) => e != entry.trim().toLowerCase()),
  );
}

class NotificationApp {
  const NotificationApp({
    required this.packageName,
    required this.label,
    required this.kind,
    this.enabled = true,
  });
  final String packageName;
  final String label;
  final NotificationAppKind kind;
  final bool enabled;

  NotificationApp copyWith({bool? enabled}) => NotificationApp(
    packageName: packageName,
    label: label,
    kind: kind,
    enabled: enabled ?? this.enabled,
  );
}

/// User-configurable allowlist of notification-source apps (CLAUDE.md 1.5).
class NotificationAppAllowlist {
  NotificationAppAllowlist(Iterable<NotificationApp> apps)
    : apps = List.unmodifiable(apps);

  /// UNVERIFIED seed except where CLAUDE.md names the package; confirm every
  /// package name on a device before release.
  factory NotificationAppAllowlist.seeded() => NotificationAppAllowlist(const [
    NotificationApp(
      packageName: 'com.google.android.apps.nbu.paisa.user',
      label: 'Google Pay',
      kind: NotificationAppKind.payment,
    ),
    NotificationApp(
      packageName: 'com.phonepe.app',
      label: 'PhonePe',
      kind: NotificationAppKind.payment,
    ),
    NotificationApp(
      packageName: 'net.one97.paytm',
      label: 'Paytm',
      kind: NotificationAppKind.payment,
    ),
    NotificationApp(
      packageName: 'in.org.npci.upiapp',
      label: 'BHIM',
      kind: NotificationAppKind.payment,
    ),
    NotificationApp(
      packageName: 'com.dreamplug.androidapp',
      label: 'CRED',
      kind: NotificationAppKind.payment,
    ),
    // Bank apps. UNVERIFIED package names: confirm on a device.
    NotificationApp(
      packageName: 'com.snapwork.hdfc',
      label: 'HDFC Bank',
      kind: NotificationAppKind.bank,
    ),
    NotificationApp(
      packageName: 'com.sbi.lotusintouch',
      label: 'SBI YONO',
      kind: NotificationAppKind.bank,
    ),
    NotificationApp(
      packageName: 'com.csam.icici.bank.imobile',
      label: 'ICICI iMobile',
      kind: NotificationAppKind.bank,
    ),
    NotificationApp(
      packageName: 'com.axis.mobile',
      label: 'Axis Mobile',
      kind: NotificationAppKind.bank,
    ),
    NotificationApp(
      packageName: 'com.msf.kbank.mobile',
      label: 'Kotak',
      kind: NotificationAppKind.bank,
    ),
    // Email apps: containers only, OFF until the user turns one on. Package
    // names are public Play identifiers but UNVERIFIED against devices.
    ..._emailApps,
  ]);

  static const List<NotificationApp> _emailApps = [
    NotificationApp(
      packageName: 'com.google.android.gm',
      label: 'Gmail',
      kind: NotificationAppKind.email,
      enabled: false,
    ),
    NotificationApp(
      packageName: 'com.samsung.android.email.provider',
      label: 'Samsung Email',
      kind: NotificationAppKind.email,
      enabled: false,
    ),
    NotificationApp(
      packageName: 'com.microsoft.office.outlook',
      label: 'Outlook',
      kind: NotificationAppKind.email,
      enabled: false,
    ),
    NotificationApp(
      packageName: 'com.yahoo.mobile.client.android.mail',
      label: 'Yahoo Mail',
      kind: NotificationAppKind.email,
      enabled: false,
    ),
    NotificationApp(
      packageName: 'ch.protonmail.android',
      label: 'Proton Mail',
      kind: NotificationAppKind.email,
      enabled: false,
    ),
  ];

  /// The seeded email apps, for merging into settings saved by older builds.
  static List<NotificationApp> get seededEmailApps => _emailApps;

  final List<NotificationApp> apps;

  NotificationApp? find(String packageName) {
    if (MessagingApps.isBlocked(packageName)) return null;
    for (final a in apps) {
      if (a.packageName == packageName) return a;
    }
    return null;
  }

  /// True only when the package is on the list AND enabled.
  bool isAllowed(String packageName) => find(packageName)?.enabled ?? false;

  NotificationAppAllowlist withEnabled(String packageName, bool enabled) =>
      NotificationAppAllowlist(
        apps.map(
          (a) =>
              a.packageName == packageName ? a.copyWith(enabled: enabled) : a,
        ),
      );

  /// Adds [app]. A personal messaging app is refused (returned list is
  /// unchanged), and an email app can only be one of the seeded containers.
  NotificationAppAllowlist withAdded(NotificationApp app) {
    if (MessagingApps.isBlocked(app.packageName)) return this;
    return NotificationAppAllowlist([
      ...apps.where((a) => a.packageName != app.packageName),
      app,
    ]);
  }
}
