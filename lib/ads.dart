import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
// google_mobile_ads exportă și el o clasă AppState; folosim pe a noastră.
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;

import 'config.dart';
import 'models.dart' show todayIso;
import 'state.dart';

/// Reclame AdMob: consimțământ GDPR (UMP), ATT pe iOS, banner și reclamă pe tot ecranul.
class Ads {
  static bool ready = false;
  static InterstitialAd? _inter;
  static RewardedAd? _rew;

  /// Cere consimțământul (obligatoriu în UE), apoi pornește AdMob.
  static Future<void> init() async {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        ConsentForm.loadAndShowConsentFormIfRequired((_) {
          if (!done.isCompleted) done.complete();
        });
      },
      (_) {
        if (!done.isCompleted) done.complete();
      },
    );
    await done.future.timeout(const Duration(seconds: 20), onTimeout: () {});
    if (!await ConsentInformation.instance.canRequestAds()) return;
    // iOS: dialogul App Tracking Transparency, o singură dată, după formularul GDPR.
    if (Config.isIos) {
      try {
        if (await AppTrackingTransparency.trackingAuthorizationStatus == TrackingStatus.notDetermined) {
          await AppTrackingTransparency.requestTrackingAuthorization();
        }
      } catch (_) {}
    }
    await MobileAds.instance.initialize();
    ready = true;
    if (Config.interstitialOnFinish || Config.interstitialFirewood) _loadInter();
    _loadRewarded();
  }

  /// Formularul de opțiuni de confidențialitate (din Setări).
  static void privacyOptions() {
    ConsentForm.showPrivacyOptionsForm((_) {});
  }

  /// Reclama pe tot ecranul se arată doar dacă e pornită din Config și respectă limitele.
  static bool shouldShowInterstitial(AppState s, String sec) {
    if (s.pro || !ready) return false;
    if (sec == 'f' && Config.interstitialFirewood) {
      final n = s.lists.where((l) => l.done && l.sec == 'f').length;
      return n > Config.firewoodSkipFirst;
    }
    if (!Config.interstitialOnFinish) return false;
    final first = DateTime.tryParse(s.firstUse) ?? DateTime.now();
    if (DateTime.now().difference(first).inDays < Config.interDelayDays) return false;
    if (s.finishes % Config.interEveryN != 0) return false;
    return s.lastAdDay != todayIso();
  }

  static void _loadRewarded() {
    if (!ready) return;
    RewardedAd.load(
      adUnitId: Config.rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rew = ad,
        onAdFailedToLoad: (_) => _rew = null,
      ),
    );
  }

  /// Reclamă cu recompensă: [onReward] rulează după ce utilizatorul o vede până la capăt și o închide.
  static void showRewarded({required VoidCallback onReward, required VoidCallback onUnavailable}) {
    final ad = _rew;
    if (ad == null) {
      onUnavailable();
      _loadRewarded();
      return;
    }
    _rew = null;
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadRewarded();
        if (earned) onReward();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _loadRewarded();
        onUnavailable();
      },
    );
    ad.show(onUserEarnedReward: (_, __) => earned = true);
  }

  static void _loadInter() {
    if (!ready) return;
    InterstitialAd.load(
      adUnitId: Config.interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _inter = ad,
        onAdFailedToLoad: (_) => _inter = null,
      ),
    );
  }

  /// Arată reclama pe tot ecranul, apoi rulează [after]. Dacă nu e încărcată, rulează direct.
  static void showInterstitial(VoidCallback after) {
    final ad = _inter;
    if (ad == null) {
      after();
      _loadInter();
      return;
    }
    _inter = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadInter();
        after();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _loadInter();
        after();
      },
    );
    ad.show();
  }
}

/// Banner afișat deasupra barei de jos în varianta gratuită.
class BannerBox extends StatefulWidget {
  const BannerBox({super.key});

  @override
  State<BannerBox> createState() => _BannerBoxState();
}

class _BannerBoxState extends State<BannerBox> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (!Ads.ready) return;
    _ad = BannerAd(
      adUnitId: Config.bannerId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          _ad = null;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad == null || !_loaded) return const SizedBox.shrink();
    return SizedBox(
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }
}
