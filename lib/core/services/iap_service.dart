import 'dart:async';
import 'dart:io';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';

class IapService {
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  late StreamSubscription<List<PurchaseDetails>> _subscription;

  // Cached flags to avoid repeated disk reads / async checks on hot paths.
  bool? _adsRemovedCache;
  bool? _huaweiCache;
  bool _listenerAttached = false;

  bool get adsRemovedCached => _adsRemovedCache ?? false;
  bool get huaweiCached => _huaweiCache ?? false;

  static const String removeAdsMonthly = 'currency.syria.usd.mo';
  static const String removeAdsYearly = 'currency.syria.usd.yr';

  Future<void> init() async {
    final Stream<List<PurchaseDetails>> purchaseUpdated = _inAppPurchase.purchaseStream;
    if (!_listenerAttached) {
      _subscription = purchaseUpdated.listen((purchaseDetailsList) {
        _listenToPurchaseUpdated(purchaseDetailsList);
      }, onDone: () {
        _subscription.cancel();
        _listenerAttached = false;
      }, onError: (error) {
        // handle error
      });
      _listenerAttached = true;
    }
  }

  void _listenToPurchaseUpdated(List<PurchaseDetails> purchaseDetailsList) async {
    for (var purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        // Show pending UI
      } else {
        if (purchaseDetails.status == PurchaseStatus.error) {
          // Handle error
        } else if (purchaseDetails.status == PurchaseStatus.purchased ||
                   purchaseDetails.status == PurchaseStatus.restored) {
          // Deliver product
          await _deliverProduct(purchaseDetails);
        }
        if (purchaseDetails.pendingCompletePurchase) {
          await _inAppPurchase.completePurchase(purchaseDetails);
        }
      }
    }
  }

  Future<void> _deliverProduct(PurchaseDetails purchaseDetails) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ads_removed', true);
    _adsRemovedCache = true;
  }

  Future<bool> isAdsRemoved() async {
    if (_adsRemovedCache != null) return _adsRemovedCache!;
    final prefs = await SharedPreferences.getInstance();
    _adsRemovedCache = prefs.getBool('ads_removed') ?? false;
    return _adsRemovedCache!;
  }

  /// Clears the cached ads-removed flag (e.g. when user re-enters premium state).
  void invalidateAdsRemovedCache() {
    _adsRemovedCache = null;
  }

  Future<bool> isHuaweiDevice() async {
    if (_huaweiCache != null) return _huaweiCache!;
    if (!Platform.isAndroid) {
      _huaweiCache = false;
      return false;
    }
    try {
      final deviceInfo = DeviceInfoPlugin();
      final androidInfo = await deviceInfo.androidInfo;
      final brand = androidInfo.brand.toLowerCase();
      final manufacturer = androidInfo.manufacturer.toLowerCase();
      final model = androidInfo.model.toLowerCase();
      // Detect Huawei and Honor (Honor devices ship with HMS and no GMS).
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
      final bool available = await _inAppPurchase.isAvailable();
      if (!available) return [];

      final ProductDetailsResponse response = await _inAppPurchase.queryProductDetails(productIds);
      return response.productDetails;
    } catch (e) {
      return [];
    }
  }

  Future<void> buyProduct(String productId) async {
    if (await isHuaweiDevice()) return; // No billing on Huawei
    
    final bool available = await _inAppPurchase.isAvailable();
    if (!available) return;

    final ProductDetailsResponse response = await _inAppPurchase.queryProductDetails({productId});
    if (response.notFoundIDs.isNotEmpty || response.productDetails.isEmpty) {
      return;
    }

    final ProductDetails productDetails = response.productDetails.first;
    final PurchaseParam purchaseParam = PurchaseParam(productDetails: productDetails);
    
    await _inAppPurchase.buyNonConsumable(purchaseParam: purchaseParam);
  }

  Future<void> restorePurchases() async {
    if (await isHuaweiDevice()) return;
    await _inAppPurchase.restorePurchases();
  }

  void dispose() {
    _subscription.cancel();
  }
}
