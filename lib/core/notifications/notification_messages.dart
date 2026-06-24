import '../../l10n/app_localizations.dart';

/// A single notification creative.
class NotifMessage {
  final String id; // m01..m20 — used for analytics + payload
  final String title;
  final String body;
  const NotifMessage(this.id, this.title, this.body);
}

/// The localizable bank of notification variants. 20 distinct (title, body)
/// pairs covering currency, gold, daily-habit and engagement angles. A random
/// one is picked per scheduled slot so content never feels repetitive.
class NotificationMessages {
  static List<NotifMessage> all(AppLocalizations l) => [
        NotifMessage('m01', l.nTitle01, l.nBody01),
        NotifMessage('m02', l.nTitle02, l.nBody02),
        NotifMessage('m03', l.nTitle03, l.nBody03),
        NotifMessage('m04', l.nTitle04, l.nBody04),
        NotifMessage('m05', l.nTitle05, l.nBody05),
        NotifMessage('m06', l.nTitle06, l.nBody06),
        NotifMessage('m07', l.nTitle07, l.nBody07),
        NotifMessage('m08', l.nTitle08, l.nBody08),
        NotifMessage('m09', l.nTitle09, l.nBody09),
        NotifMessage('m10', l.nTitle10, l.nBody10),
        NotifMessage('m11', l.nTitle11, l.nBody11),
        NotifMessage('m12', l.nTitle12, l.nBody12),
        NotifMessage('m13', l.nTitle13, l.nBody13),
        NotifMessage('m14', l.nTitle14, l.nBody14),
        NotifMessage('m15', l.nTitle15, l.nBody15),
        NotifMessage('m16', l.nTitle16, l.nBody16),
        NotifMessage('m17', l.nTitle17, l.nBody17),
        NotifMessage('m18', l.nTitle18, l.nBody18),
        NotifMessage('m19', l.nTitle19, l.nBody19),
        NotifMessage('m20', l.nTitle20, l.nBody20),
      ];
}
