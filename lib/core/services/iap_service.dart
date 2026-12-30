import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';

/// Singleton: every caller shares one ads-removed state. Before this fix
/// each `IapService()` created a fresh instance with its own cache, so a
/// purchase delivered on the premium page never reached the already-mounted
/// banner/native widgets or AdsService.
class IapService {
  static final IapService _instance = IapService._internal();
  factory IapService() => _instance;
  IapService._internal();

  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  bool _pro = false;
  DateTime? _hideAdsUntil;
  bool? _huaweiCache;
  bool _listenerAttached = false;

  /// True when ads must not load or render: paid Pro, or the rewarded
  /// 24-hour hide is still active. Widgets listen and collapse at once.
  final ValueNotifier<bool> adsRemovedNotifier = ValueNotifier<bool>(false);

  bool get adsRemovedCached => adsRemovedNotifier.value;
  bool get isPro => _pro;
  bool get huaweiCached => _huaweiCache ?? false;

  static const String removeAdsMonthly = 'currency.syria.usd.mo';
  static const String removeAdsYearly = 'currency.syria.usd.yr';
  static const String _proKey = 'ads_removed';
  static const String _hideUntilKey = 'ads_hide_until_ms';

  void _publish() {
    final hideActive =
        _hideAdsUntil != null && DateTime.now().isBefore(_hideAdsUntil!);
    adsRemovedNotifier.value = _pro || hideActive;
  }

  Future<void> refresh() async {
    final prefs = await SharedPreferences.getInstance();
    _pro = prefs.getBool(_proKey) ?? false;
    final ms = prefs.getInt(_hideUntilKey);
    _hideAdsUntil =
        ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
    _publish();
  }

  Future<bool> isAdsRemoved() async {
    await refresh();
    return adsRemovedNotifier.value;
  }

  /// Genuine rewarded reward: hide every ad format for 24 hours.
  Future<void> grantRewardedHide() async {
    _hideAdsUntil = DateTime.now().add(const Duration(hours: 24));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_hideUntilKey, _hideAdsUntil!.millisecondsSinceEpoch);
    _publish();
  }

  Future<void> init() async {
    await refresh();
    if (_listenerAttached) return;
    _listenerAttached = true;
    _subscription = _inAppPurchase.purchaseStream.listen(
      _listenToPurchaseUpdated,
      onDone: () {
        _subscription?.cancel();
        _listenerAttached = false;
      },
      onError: (_) {},
    );
  }

  void _listenToPurchaseUpdated(List<PurchaseDetails> list) async {
    for (final purchase in list) {
      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        await _deliverProduct();
      }
      if (purchase.pendingCompletePurchase) {
        await _inAppPurchase.completePurchase(purchase);
      }
    }
  }

  Future<void> _deliverProduct() async {
    _pro = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_proKey, true);
    _publish();
  }

  void invalidateAdsRemovedCache() {
    refresh();
  }

  Future<bool> isHuaweiDevice() async {
    if (_huaweiCache != null) return _huaweiCache!;
    if (!Platform.isAndroid) {
      _huaweiCache = false;
      return false;
    }
    try {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      final brand = androidInfo.brand.toLowerCase();
      final manufacturer = androidInfo.manufacturer.toLowerCase();
      final model = androidInfo.model.toLowerCase();
      _huaweiCache = brand.contains('huawei') ||
          manufacturer.contains('huawei') ||
          brand.contains('honor') ||
          manufacturer.contains('honor') ||
          model.contains('honor');
      return _huaweiCache!;
    } catch (_) {
      _huaweiCache = false;
      return false;
    }
  }

  Future<List<ProductDetails>> queryProducts(Set<String> productIds) async {
    try {
      if (await isHuaweiDevice()) return [];
      if (!await _inAppPurchase.isAvailable()) return [];
      final response =
          await _inAppPurchase.queryProductDetails(productIds);
      return response.productDetails;
    } catch (_) {
      return [];
    }
  }

  Future<void> buyProduct(String productId) async {
    if (await isHuaweiDevice()) return;
    if (!await _inAppPurchase.isAvailable()) return;
    final response =
        await _inAppPurchase.queryProductDetails({productId});
    if (response.notFoundIDs.isNotEmpty || response.productDetails.isEmpty) {
      return;
    }
    await _inAppPurchase.buyNonConsumable(
      purchaseParam:
          PurchaseParam(productDetails: response.productDetails.first),
    );
  }

  Future<void> restorePurchases() async {
    if (await isHuaweiDevice()) return;
    await init();
    await _inAppPurchase.restorePurchases();
  }

  /// Singleton lives for the app session; disposing it from a page used to
  /// cancel the shared purchase listener. Intentionally a no-op.
  void dispose() {}
}
