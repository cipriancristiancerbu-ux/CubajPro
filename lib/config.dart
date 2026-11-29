import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// Setări de publicare. Înainte de lansare completează ID-urile reale
/// din AdMob și adresele paginilor legale (vezi README.md → „Înainte de publicare”).
class Config {
  static const appName = 'CubajPro - Cubaj Lemn';

  // ---------- AdMob: ID-urile UNITĂȚILOR de reclamă (format ca-app-pub-XXXX/YYYY) ----------
  // Android
  static const _bannerAndroid = 'ca-app-pub-3940256099942544/6300978111';
  static const _interAndroid = 'ca-app-pub-3940256099942544/1033173712';
  static const _rewardedAndroid = 'ca-app-pub-3940256099942544/5224354917';
  // iOS (în AdMob, aplicația iOS are unități separate)
  static const _bannerIos = 'ca-app-pub-3940256099942544/2934735716';
  static const _interIos = 'ca-app-pub-3940256099942544/4411468910';
  static const _rewardedIos = 'ca-app-pub-3940256099942544/1712485313';

  // ID-urile oficiale de TEST Google – folosite automat în modul debug,
  // ca să nu dai click din greșeală pe reclame reale.
  static const _testIds = {
    'bannerA': 'ca-app-pub-3940256099942544/6300978111',
    'interA': 'ca-app-pub-3940256099942544/1033173712',
    'rewardA': 'ca-app-pub-3940256099942544/5224354917',
    'bannerI': 'ca-app-pub-3940256099942544/2934735716',
    'interI': 'ca-app-pub-3940256099942544/4411468910',
    'rewardI': 'ca-app-pub-3940256099942544/1712485313',
  };

  static bool get isIos => !kIsWeb && Platform.isIOS;

  static String _pick(String a, String i, String testA, String testI) {
    if (kDebugMode) return isIos ? _testIds[testI]! : _testIds[testA]!;
    return isIos ? i : a;
  }

  static String get bannerId => _pick(_bannerAndroid, _bannerIos, 'bannerA', 'bannerI');
  static String get interstitialId => _pick(_interAndroid, _interIos, 'interA', 'interI');
  static String get rewardedId => _pick(_rewardedAndroid, _rewardedIos, 'rewardA', 'rewardI');

  /// Adevărat cât timp în cod au rămas ID-urile de test (verificat și la build).
  static bool get usesTestAds => _bannerAndroid.contains('3940256099942544') || _bannerIos.contains('3940256099942544');

  // Reclama pe tot ecranul la finalizarea listei. OPRITĂ la lansare.
  // Când vrei s-o pornești: true, apoi publici o actualizare.
  static const interstitialOnFinish = false;
  static const interDelayDays = 7; // nu în primele N zile de utilizare
  static const interEveryN = 3; // la fiecare a N-a listă finalizată
  // (maxim o reclamă pe zi)

  // Lemn de foc (folosit mai ales de persoane fizice): reclamă pe tot ecranul
  // la salvarea fiecărei liste, în varianta gratuită. PORNITĂ.
  static const interstitialFirewood = true;
  static const firewoodSkipFirst = 1; // prima listă de lemn de foc fără reclamă

  // Cererea de notă în magazin, după a N-a listă finalizată (o singură dată).
  static const reviewAfterLists = 3;

  // ID-urile abonamentelor – ACELEAȘI în Google Play Console și App Store Connect.
  static const subMonthly = 'cubajpro_lunar';
  static const subYearly = 'cubajpro_anual';
  static const subIds = {subMonthly, subYearly};

  /// iOS: pune true doar dacă ai configurat în App Store Connect o ofertă
  /// introductivă „7 zile gratuit” la abonamente (altfel textul nu apare).
  static const iosTrialOffered = false;

  // Limita de rânduri pe listă în varianta gratuită. 0 = nelimitat.
  static const freeRows = 0;

  // Paginile legale publice (obligatorii în Google Play și App Store).
  // Cu GitHub Pages: https://UTILIZATOR.github.io/DEPOZIT/privacy.html (vezi folderul docs/).
  static const privacyUrl = 'https://exemplu.ro/cubajpro/privacy.html';
  static const termsUrl = 'https://exemplu.ro/cubajpro/terms.html';

  /// Pagina magazinului unde utilizatorul își gestionează / anulează abonamentul.
  static String get manageSubscriptionsUrl => isIos
      ? 'https://apps.apple.com/account/subscriptions'
      : 'https://play.google.com/store/account/subscriptions?package=ro.cubajpro.cubajpro';

  static String get storeName => isIos ? 'App Store' : 'Google Play';
}
