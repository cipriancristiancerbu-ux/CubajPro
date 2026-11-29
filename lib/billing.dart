import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

import 'config.dart';
import 'state.dart';

/// Abonamentul Pro: Google Play Billing pe Android, StoreKit 2 pe iOS.
class Billing {
  Billing(this.s);

  final AppState s;
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  bool available = false;
  List<ProductDetails> products = [];
  final Set<String> _iosTrialEligible = {};

  List<ProductDetails> _of(String id) => products.where((p) => p.id == id).toList();

  /// Android: adevărat dacă intrarea e o ofertă (ex. 7 zile gratuit), nu planul de bază.
  bool _isOffer(ProductDetails p) {
    if (p is GooglePlayProductDetails) {
      final i = p.subscriptionIndex;
      final offers = p.productDetails.subscriptionOfferDetails;
      if (i != null && offers != null && i < offers.length) return offers[i].offerId != null;
    }
    return false;
  }

  /// Planul de bază (pentru prețul afișat).
  ProductDetails? product(String id) {
    final l = _of(id);
    for (final p in l) {
      if (!_isOffer(p)) return p;
    }
    return l.isEmpty ? null : l.first;
  }

  /// Android: Google trimite doar ofertele pentru care utilizatorul e eligibil.
  /// iOS: oferta introductivă trebuie declarată în Config și utilizatorul să fie eligibil.
  bool hasTrial(String id) => Config.isIos ? _iosTrialEligible.contains(id) : _of(id).any(_isOffer);

  ProductDetails? _buyable(String id) {
    for (final p in _of(id)) {
      if (_isOffer(p)) return p;
    }
    return product(id);
  }

  Future<void> init() async {
    try {
      available = await _iap.isAvailable();
      if (!available) return;
      _sub = _iap.purchaseStream.listen(_onPurchases, onError: (_) {});
      final r = await _iap.queryProductDetails(Config.subIds);
      products = r.productDetails;
      if (Config.isIos && Config.iosTrialOffered) await _checkIosTrial();
      await refresh();
      s.changed();
    } catch (_) {
      // fără magazin (emulator, fără cont): rămâne starea salvată
    }
  }

  Future<void> _checkIosTrial() async {
    for (final id in Config.subIds) {
      try {
        if (await SK2Product.isIntroductoryOfferEligible(id)) _iosTrialEligible.add(id);
      } catch (_) {}
    }
  }

  /// Verifică abonamentele active. Dacă abonamentul a expirat, Pro se oprește.
  Future<void> refresh() async {
    try {
      if (Config.isIos) {
        // StoreKit 2: doar tranzacțiile active (neexpirate, nerambursate). Nu cere parola Apple.
        final ent = await SK2Transaction.currentEntitlements();
        s.setPro(ent.any((t) => Config.subIds.contains(t.productId)));
        return;
      }
      final add = _iap.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
      final r = await add.queryPastPurchases();
      if (r.error != null) return;
      final active = r.pastPurchases.any((p) => Config.subIds.contains(p.productID));
      s.setPro(active);
      for (final p in r.pastPurchases) {
        if (p.pendingCompletePurchase) await _iap.completePurchase(p);
      }
    } catch (_) {}
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if ((p.status == PurchaseStatus.purchased || p.status == PurchaseStatus.restored) &&
          Config.subIds.contains(p.productID)) {
        s.setPro(true);
      }
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
    }
  }

  Future<bool> buy(String id) async {
    final pd = _buyable(id);
    if (pd == null) return false;
    return _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: pd));
  }

  /// Butonul „Restaurează”. Pe iOS sincronizează cu App Store (poate cere parola Apple).
  Future<void> restore() async {
    try {
      await _iap.restorePurchases();
    } catch (_) {}
    await refresh();
  }

  void dispose() => _sub?.cancel();
}
